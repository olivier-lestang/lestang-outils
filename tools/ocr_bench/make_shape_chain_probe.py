#!/usr/bin/env python3
"""Generate tiny benchmark-only ONNX graphs around the OCR shape chain.

These models are diagnostics only. They do not modify the OCR assets or the
production graph. The input is a rank-4 float tensor with a dynamic batch;
the native probe runs it with batch=1, height=48 and width=320.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import onnx
from onnx import TensorProto, helper


INPUT_SHAPE = ["batch", 3, 48, 320]
STATIC_INPUT_SHAPE = [1, 3, 48, 320]


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def initializer(name: str, data_type: int, shape: List[int], values: list):
    return helper.make_tensor(name, data_type, shape, values)


def make_model(
    name: str,
    nodes: list,
    output_shape: List[int],
    initializers: Optional[list] = None,
) -> onnx.ModelProto:
    input_info = helper.make_tensor_value_info(
        "input", TensorProto.FLOAT, INPUT_SHAPE
    )
    output_info = helper.make_tensor_value_info(
        "output", TensorProto.FLOAT, output_shape
    )
    graph = helper.make_graph(
        nodes,
        "shape_chain_probe_" + name,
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


def slice_and_reshape_nodes(shape_name: str) -> list:
    """Reproduce Shape -> Slice -> Concat -> Reshape after shape_name."""
    return [
        helper.make_node(
            "Slice",
            [shape_name, "slice_starts", "slice_ends", "slice_axes"],
            ["sliced_shape"],
            name="Slice.probe",
        ),
        helper.make_node(
            "Concat",
            ["sliced_shape", "concat_minus_one"],
            ["reshape_shape"],
            name="Concat.probe",
            axis=0,
        ),
        helper.make_node(
            "Reshape",
            ["input", "reshape_shape"],
            ["output"],
            name="Reshape.probe",
        ),
    ]


def common_initializers() -> list:
    return [
        initializer("slice_starts", TensorProto.INT64, [1], [0]),
        initializer("slice_ends", TensorProto.INT64, [1], [2]),
        initializer("slice_axes", TensorProto.INT64, [1], [0]),
        initializer("concat_minus_one", TensorProto.INT64, [1], [-1]),
    ]


def shape_node() -> object:
    return helper.make_node(
        "Shape", ["input"], ["shape_i64"], name="Shape.probe"
    )


def build_models() -> Dict[str, Tuple[onnx.ModelProto, str]]:
    models = {}
    dynamic_output_shape = ["batch", 3, 48, 320]

    # Baseline: the same operator chain as the local recognition graph.
    models["shape_chain_baseline"] = (
        make_model(
            "shape_chain_baseline",
            [shape_node()] + slice_and_reshape_nodes("shape_i64"),
            dynamic_output_shape,
            common_initializers(),
        ),
        "Shape -> Slice -> Concat -> Reshape",
    )

    # Identity tests whether a non-Shape boundary changes EP partitioning.
    models["shape_identity_chain"] = (
        make_model(
            "shape_identity_chain",
            [
                shape_node(),
                helper.make_node(
                    "Identity",
                    ["shape_i64"],
                    ["shape_identity"],
                    name="Identity.after_shape",
                ),
            ]
            + slice_and_reshape_nodes("shape_identity"),
            dynamic_output_shape,
            common_initializers(),
        ),
        "Shape -> Identity -> Slice -> Concat -> Reshape",
    )

    # A round-trip Cast preserves INT64 shape values but breaks the direct
    # Shape -> Slice/Concat lineage. It is diagnostic, not an asset rewrite.
    models["shape_cast_roundtrip_chain"] = (
        make_model(
            "shape_cast_roundtrip_chain",
            [
                shape_node(),
                helper.make_node(
                    "Cast",
                    ["shape_i64"],
                    ["shape_float"],
                    name="Cast.shape_to_float",
                    to=TensorProto.FLOAT,
                ),
                helper.make_node(
                    "Cast",
                    ["shape_float"],
                    ["shape_roundtrip_i64"],
                    name="Cast.shape_to_int64",
                    to=TensorProto.INT64,
                ),
            ]
            + slice_and_reshape_nodes("shape_roundtrip_i64"),
            dynamic_output_shape,
            common_initializers(),
        ),
        "Shape -> Cast(FLOAT) -> Cast(INT64) -> Slice -> Concat -> Reshape",
    )

    # Control without Shape: a constant shape vector feeds the same
    # Slice -> Concat -> Reshape chain. The native probe uses batch=1.
    constant_initializers = common_initializers() + [
        initializer(
            "constant_shape",
            TensorProto.INT64,
            [4],
            STATIC_INPUT_SHAPE,
        )
    ]
    models["constant_chain_control"] = (
        make_model(
            "constant_chain_control",
            slice_and_reshape_nodes("constant_shape"),
            STATIC_INPUT_SHAPE,
            constant_initializers,
        ),
        "Constant INT64 shape -> Slice -> Concat -> Reshape (no Shape)",
    )

    return models


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("tools/ocr_bench/reports/shape-chain-probe"),
        help="directory for the minimal ONNX files and manifest",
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
    for name, (model, description) in models.items():
        path = args.output_dir / (name + ".onnx")
        onnx.save(model, str(path))
        models_manifest.append(
            {
                "name": name,
                "path": str(path),
                "sha256": sha256_of(path),
                "description": description,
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
        print(f"make_shape_chain_probe: {error}", file=sys.stderr)
        raise SystemExit(1)
