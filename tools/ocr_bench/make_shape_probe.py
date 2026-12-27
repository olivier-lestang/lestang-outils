#!/usr/bin/env python3
"""Generate tiny synthetic ONNX graphs for DML integer shape-op diagnostics."""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import List

import onnx
from onnx import TensorProto, helper


VARIANTS = {
    "int64": TensorProto.INT64,
    "int32": TensorProto.INT32,
    "float32": TensorProto.FLOAT,
}


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def make_initializer(name: str, data_type: int, values: List[int]):
    return helper.make_tensor(name, data_type, [len(values)], values)


def make_model(variant: str, data_type: int) -> onnx.ModelProto:
    # A dynamic batch dimension prevents complete constant folding while the
    # probe still supplies a concrete rank-4 input at run time.
    input_info = helper.make_tensor_value_info(
        "input", TensorProto.FLOAT, ["batch", 3, 48, 320]
    )
    output_info = helper.make_tensor_value_info(
        "shape_result", data_type, [3]
    )

    nodes = [
        helper.make_node("Shape", ["input"], ["shape_i64"], name="Shape.probe")
    ]
    shape_name = "shape_i64"
    if data_type != TensorProto.INT64:
        target_name = "shape_" + variant
        nodes.append(
            helper.make_node(
                "Cast",
                ["shape_i64"],
                [target_name],
                name="Cast.to_" + variant,
                to=data_type,
            )
        )
        shape_name = target_name

    prefix = "probe_" + variant
    starts = prefix + "_starts"
    ends = prefix + "_ends"
    axes = prefix + "_axes"
    minus_one = prefix + "_minus_one"
    # Slice indices are integers independently of the data tensor type.
    initializers = [
        make_initializer(starts, TensorProto.INT64, [0]),
        make_initializer(ends, TensorProto.INT64, [2]),
        make_initializer(axes, TensorProto.INT64, [0]),
        make_initializer(minus_one, data_type, [-1]),
    ]
    nodes.extend(
        [
            helper.make_node(
                "Slice",
                [shape_name, starts, ends, axes],
                ["sliced_shape"],
                name="Slice.probe",
            ),
            helper.make_node(
                "Concat",
                ["sliced_shape", minus_one],
                ["shape_result"],
                name="Concat.probe",
                axis=0,
            ),
        ]
    )

    graph = helper.make_graph(
        nodes,
        "shape_probe_" + variant,
        [input_info],
        [output_info],
        initializer=initializers,
    )
    model = helper.make_model(
        graph, opset_imports=[helper.make_opsetid("", 11)]
    )
    # Keep the IR version compatible with the pinned Windows ML runtime.
    model.ir_version = 8
    onnx.checker.check_model(model)
    return model


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("tools/ocr_bench/reports/shape-probe"),
        help="directory for the synthetic ONNX files and manifest",
    )
    parser.add_argument(
        "--force", action="store_true", help="allow replacing existing outputs"
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    manifest_path = args.output_dir / "manifest.json"
    output_paths = [
        args.output_dir / ("shape_" + variant + ".onnx") for variant in VARIANTS
    ] + [manifest_path]
    existing = [path for path in output_paths if path.exists()]
    if existing and not args.force:
        raise ValueError(
            "output already exists (use --force to replace it): "
            + str(existing[0])
        )
    args.output_dir.mkdir(parents=True, exist_ok=True)
    models_manifest = []
    for variant, data_type in VARIANTS.items():
        path = args.output_dir / ("shape_" + variant + ".onnx")
        model = make_model(variant, data_type)
        onnx.save(model, str(path))
        models_manifest.append(
            {
                "variant": variant,
                "path": str(path),
                "sha256": sha256_of(path),
                "shape_tensor_type": TensorProto.DataType.Name(data_type),
            }
        )
    manifest_path.write_text(
        json.dumps({"models": models_manifest}, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps({"output_dir": str(args.output_dir), "models": len(VARIANTS)}))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f"make_shape_probe: {error}", file=sys.stderr)
        raise SystemExit(1)
