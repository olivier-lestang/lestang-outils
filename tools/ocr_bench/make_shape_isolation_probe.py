#!/usr/bin/env python3
"""Generate minimal ONNX graphs for Shape and Cast DML diagnostics."""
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
DYNAMIC_INPUT_SHAPE = ["batch", 3, 48, 320]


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
    nodes: list,
    output_type: int,
    output_shape: List[int],
    initializers: Optional[list] = None,
    dynamic_input: bool = False,
) -> onnx.ModelProto:
    input_shape = DYNAMIC_INPUT_SHAPE if dynamic_input else INPUT_SHAPE
    input_info = helper.make_tensor_value_info(
        "input", TensorProto.FLOAT, input_shape
    )
    output_info = helper.make_tensor_value_info(
        "output", output_type, output_shape
    )
    graph = helper.make_graph(
        nodes,
        "shape_isolation_probe_" + name,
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


def shape_node():
    return helper.make_node(
        "Shape", ["input"], ["shape_i64"], name="Shape.isolation"
    )


def slice_node(data_name: str, name: str):
    return helper.make_node(
        "Slice",
        [data_name, "slice_starts", "slice_ends", "slice_axes"],
        ["output"],
        name=name,
    )


def slice_initializers(axis: int) -> list:
    return [
        make_initializer("slice_starts", TensorProto.INT64, [1], [0]),
        make_initializer("slice_ends", TensorProto.INT64, [1], [2]),
        make_initializer("slice_axes", TensorProto.INT64, [1], [axis]),
    ]


def cast_node(input_name: str, output_name: str, target_type: int, name: str):
    return helper.make_node(
        "Cast", [input_name], [output_name], name=name, to=target_type
    )


def build_models() -> Dict[str, Tuple[onnx.ModelProto, str]]:
    models = {}

    models["shape_slice_int64"] = (
        make_model(
            "shape_slice_int64",
            [
                shape_node(),
                slice_node("shape_i64", "Slice.after_shape"),
            ],
            TensorProto.INT64,
            [2],
            slice_initializers(0),
            dynamic_input=True,
        ),
        "Shape followed by Slice INT64",
    )

    models["shape_concat_int64"] = (
        make_model(
            "shape_concat_int64",
            [
                shape_node(),
                helper.make_node(
                    "Concat",
                    ["shape_i64", "concat_minus_one"],
                    ["output"],
                    name="Concat.after_shape",
                    axis=0,
                ),
            ],
            TensorProto.INT64,
            [5],
            [
                make_initializer(
                    "concat_minus_one", TensorProto.INT64, [1], [-1]
                )
            ],
            dynamic_input=True,
        ),
        "Shape followed by Concat INT64",
    )

    for suffix, target_type in (
        ("int32", TensorProto.INT32),
        ("float32", TensorProto.FLOAT),
    ):
        name = "shape_cast_" + suffix
        models[name] = (
            make_model(
                name,
                [
                    shape_node(),
                    cast_node(
                        "shape_i64",
                        "output",
                        target_type,
                        "Cast.after_shape_" + suffix,
                    ),
                ],
                target_type,
                [4],
                dynamic_input=True,
            ),
            "Shape followed by Cast to " + suffix,
        )

    models["cast_int64_slice_int64"] = (
        make_model(
            "cast_int64_slice_int64",
            [
                cast_node(
                    "input", "cast_i64", TensorProto.INT64, "Cast.to_int64"
                ),
                slice_node("cast_i64", "Slice.after_cast_int64"),
            ],
            TensorProto.INT64,
            [1, 3, 2, 320],
            slice_initializers(2),
        ),
        "Cast to INT64 followed by Slice INT64",
    )

    models["cast_int64_concat_int64"] = (
        make_model(
            "cast_int64_concat_int64",
            [
                cast_node(
                    "input", "cast_i64", TensorProto.INT64, "Cast.to_int64"
                ),
                helper.make_node(
                    "Concat",
                    ["cast_i64", "concat_extra_int64"],
                    ["output"],
                    name="Concat.after_cast_int64",
                    axis=3,
                ),
            ],
            TensorProto.INT64,
            [1, 3, 48, 321],
            [
                make_initializer(
                    "concat_extra_int64",
                    TensorProto.INT64,
                    [1, 3, 48, 1],
                    [0] * (1 * 3 * 48),
                )
            ],
        ),
        "Cast to INT64 followed by Concat INT64",
    )

    for suffix, target_type in (
        ("int32", TensorProto.INT32),
        ("float32", TensorProto.FLOAT),
    ):
        name = "cast_int64_cast_" + suffix
        models[name] = (
            make_model(
                name,
                [
                    cast_node(
                        "input", "cast_i64", TensorProto.INT64, "Cast.to_int64"
                    ),
                    cast_node(
                        "cast_i64",
                        "output",
                        target_type,
                        "Cast.int64_to_" + suffix,
                    ),
                ],
                target_type,
                INPUT_SHAPE,
            ),
            "Cast INT64 followed by Cast to " + suffix,
        )

    return models


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("tools/ocr_bench/reports/shape-isolation-probe"),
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
        print(f"make_shape_isolation_probe: {error}", file=sys.stderr)
        raise SystemExit(1)
