#!/usr/bin/env python3
"""Generate isolated ONNX operator probes for DML diagnostics."""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import onnx
from onnx import TensorProto, helper


INPUT_SHAPE = [1, 3, 48, 320]


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def make_initializer(name: str, data_type: int, shape: List[int], values: list):
    return helper.make_tensor(name, data_type, shape, values)


def make_model(
    name: str,
    node,
    output_type: int,
    output_shape: List[int],
    initializers: Optional[list] = None,
) -> onnx.ModelProto:
    input_info = helper.make_tensor_value_info(
        "input", TensorProto.FLOAT, INPUT_SHAPE
    )
    output_info = helper.make_tensor_value_info(
        "output", output_type, output_shape
    )
    graph = helper.make_graph(
        [node],
        "operator_probe_" + name,
        [input_info],
        [output_info],
        initializer=initializers or [],
    )
    model = helper.make_model(
        graph, opset_imports=[helper.make_opsetid("", 11)]
    )
    # Keep the IR version compatible with the pinned Windows ML runtime.
    model.ir_version = 8
    onnx.checker.check_model(model)
    return model


def build_models() -> Dict[str, Tuple[onnx.ModelProto, str]]:
    models = {}

    slice_initializers = [
        make_initializer("slice_starts", TensorProto.INT64, [1], [0]),
        make_initializer("slice_ends", TensorProto.INT64, [1], [2]),
        make_initializer("slice_axes", TensorProto.INT64, [1], [2]),
    ]
    slice_node = helper.make_node(
        "Slice",
        ["input", "slice_starts", "slice_ends", "slice_axes"],
        ["output"],
        name="Slice.isolated",
    )
    models["slice_float32"] = (
        make_model(
            "slice_float32",
            slice_node,
            TensorProto.FLOAT,
            [1, 3, 2, 320],
            slice_initializers,
        ),
        "Slice",
    )

    concat_initializers = [
        make_initializer(
            "concat_extra",
            TensorProto.FLOAT,
            [1, 3, 48, 1],
            [0.0] * (1 * 3 * 48),
        )
    ]
    concat_node = helper.make_node(
        "Concat",
        ["input", "concat_extra"],
        ["output"],
        name="Concat.isolated",
        axis=3,
    )
    models["concat_float32"] = (
        make_model(
            "concat_float32",
            concat_node,
            TensorProto.FLOAT,
            [1, 3, 48, 321],
            concat_initializers,
        ),
        "Concat",
    )

    for suffix, target_type in (
        ("int32", TensorProto.INT32),
        ("int64", TensorProto.INT64),
        ("float16", TensorProto.FLOAT16),
    ):
        name = "cast_float32_to_" + suffix
        cast_node = helper.make_node(
            "Cast",
            ["input"],
            ["output"],
            name="Cast.isolated_" + suffix,
            to=target_type,
        )
        models[name] = (
            make_model(name, cast_node, target_type, INPUT_SHAPE),
            "Cast",
        )

    return models


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("tools/ocr_bench/reports/operator-probe"),
        help="directory for the isolated ONNX files and manifest",
    )
    parser.add_argument(
        "--force", action="store_true", help="allow replacing existing outputs"
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    models = build_models()
    manifest_path = args.output_dir / "manifest.json"
    output_paths = [
        args.output_dir / (name + ".onnx") for name in models
    ] + [manifest_path]
    existing = [path for path in output_paths if path.exists()]
    if existing and not args.force:
        raise ValueError(
            "output already exists (use --force to replace it): "
            + str(existing[0])
        )
    args.output_dir.mkdir(parents=True, exist_ok=True)
    models_manifest = []
    for name, (model, operator) in models.items():
        path = args.output_dir / (name + ".onnx")
        onnx.save(model, str(path))
        models_manifest.append(
            {
                "name": name,
                "path": str(path),
                "sha256": sha256_of(path),
                "operator": operator,
            }
        )
    manifest_path.write_text(
        json.dumps({"models": models_manifest}, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps({"output_dir": str(args.output_dir), "models": len(models)}))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f"make_operator_probe: {error}", file=sys.stderr)
        raise SystemExit(1)
