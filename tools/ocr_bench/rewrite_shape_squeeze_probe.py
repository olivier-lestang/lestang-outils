#!/usr/bin/env python3
"""Create a diagnostic OCR graph with a Shape chain replaced by Squeeze.

The source model is never modified. The rewrite is refused unless the exact
Shape -> Slice -> Concat -> Reshape chain, its constants, its static dimension,
and all intermediate tensor consumers match the expected diagnostic pattern.
No inference, accuracy validation, or production asset change is performed.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional

import onnx
from onnx import numpy_helper


SHAPE_NODE = "Shape.2"
SLICE_NODE = "Slice.2"
CONCAT_NODE = "Concat.2"
RESHAPE_NODE = "Reshape.54"
DATA_TENSOR = "p2o.pd_op.add.65.0"
SHAPE_TENSOR = "Shape.3"
SLICE_TENSOR = "helper.slice.0"
CONCAT_TENSOR = "Concat.3"
OUTPUT_TENSOR = "p2o.pd_op.flatten.0.0"
SQUEEZE_NODE = "Squeeze.diagnostic"
REMOVED_NODES = {SHAPE_NODE, SLICE_NODE, CONCAT_NODE, RESHAPE_NODE}


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def find_node(model: onnx.ModelProto, name: str) -> onnx.NodeProto:
    matches = [node for node in model.graph.node if node.name == name]
    require(len(matches) == 1, f"expected one node named {name}, found {len(matches)}")
    return matches[0]


def dimension_value(dim: onnx.TensorShapeProto.Dimension) -> Any:
    if dim.HasField("dim_value"):
        return dim.dim_value
    if dim.HasField("dim_param"):
        return dim.dim_param
    return None


def tensor_shape(model: onnx.ModelProto, name: str) -> Optional[List[Any]]:
    for group in (model.graph.input, model.graph.output, model.graph.value_info):
        for value in group:
            if value.name == name and value.type.HasField("tensor_type"):
                return [
                    dimension_value(dim)
                    for dim in value.type.tensor_type.shape.dim
                ]
    return None


def require_initializer_value(
    model: onnx.ModelProto, name: str, expected: int
) -> None:
    matches = [item for item in model.graph.initializer if item.name == name]
    require(len(matches) == 1, f"expected one initializer named {name}")
    values = numpy_helper.to_array(matches[0]).reshape(-1).tolist()
    require(
        len(values) == 1 and int(values[0]) == expected,
        f"initializer {name} must contain only {expected}",
    )


def require_node(
    model: onnx.ModelProto, name: str, op_type: str, inputs: List[str], outputs: List[str]
) -> onnx.NodeProto:
    node = find_node(model, name)
    require(node.domain == "", f"{name} must use the default ONNX domain")
    require(node.op_type == op_type, f"{name} must be {op_type}, found {node.op_type}")
    require(list(node.input) == inputs, f"unexpected inputs for {name}: {list(node.input)}")
    require(list(node.output) == outputs, f"unexpected outputs for {name}: {list(node.output)}")
    return node


def validate_and_rewrite(model: onnx.ModelProto) -> Dict[str, Any]:
    require(
        any(item.domain == "" and item.version == 11 for item in model.opset_import),
        "the diagnostic rewrite requires the default opset 11",
    )

    shape = require_node(
        model, SHAPE_NODE, "Shape", [DATA_TENSOR], [SHAPE_TENSOR]
    )
    require(not shape.attribute, "Shape.2 must not restrict start/end attributes")

    slice_node = require_node(
        model,
        SLICE_NODE,
        "Slice",
        [SHAPE_TENSOR, "helper.constant.43", "helper.constant.44", "helper.constant.42"],
        [SLICE_TENSOR],
    )
    require(not slice_node.attribute, "Slice.2 must use opset 11 inputs")
    require_initializer_value(model, "helper.constant.43", 0)
    require_initializer_value(model, "helper.constant.44", 2)
    require_initializer_value(model, "helper.constant.42", 0)

    concat = require_node(
        model,
        CONCAT_NODE,
        "Concat",
        [SLICE_TENSOR, "helper.constant.41"],
        [CONCAT_TENSOR],
    )
    require(
        len(concat.attribute) == 1
        and concat.attribute[0].name == "axis"
        and concat.attribute[0].i == 0,
        "Concat.2 must concatenate on axis 0",
    )
    require_initializer_value(model, "helper.constant.41", -1)

    reshape = require_node(
        model, RESHAPE_NODE, "Reshape", [DATA_TENSOR, CONCAT_TENSOR], [OUTPUT_TENSOR]
    )
    for attribute in reshape.attribute:
        require(
            attribute.name != "allowzero" or attribute.i == 0,
            "Reshape.54 with allowzero=1 is not equivalent to Squeeze",
        )

    input_shape = tensor_shape(model, DATA_TENSOR)
    output_shape = tensor_shape(model, OUTPUT_TENSOR)
    require(input_shape is not None and len(input_shape) == 4, "input must have rank 4 metadata")
    require(input_shape[2] == 1, f"input dimension 2 must be static 1, found {input_shape[2]}")
    expected_output_shape = input_shape[:2] + input_shape[3:]
    require(
        output_shape == expected_output_shape,
        f"output metadata {output_shape} does not match Squeeze metadata {expected_output_shape}",
    )

    consumers: Dict[str, List[str]] = {}
    for node in model.graph.node:
        for input_name in node.input:
            consumers.setdefault(input_name, []).append(node.name)
    require(
        consumers.get(SHAPE_TENSOR) == [SLICE_NODE],
        f"{SHAPE_TENSOR} must have only {SLICE_NODE} as consumer",
    )
    require(
        consumers.get(SLICE_TENSOR) == [CONCAT_NODE],
        f"{SLICE_TENSOR} must have only {CONCAT_NODE} as consumer",
    )
    require(
        consumers.get(CONCAT_TENSOR) == [RESHAPE_NODE],
        f"{CONCAT_TENSOR} must have only {RESHAPE_NODE} as consumer",
    )
    graph_outputs = {value.name for value in model.graph.output}
    require(
        not graph_outputs.intersection({SHAPE_TENSOR, SLICE_TENSOR, CONCAT_TENSOR}),
        "an intermediate shape tensor is also a graph output",
    )

    node_indices = {node.name: index for index, node in enumerate(model.graph.node)}
    require(
        node_indices[SHAPE_NODE] < node_indices[SLICE_NODE] < node_indices[CONCAT_NODE] < node_indices[RESHAPE_NODE],
        "the shape chain is not in the expected topological order",
    )
    require(
        not any(node.name == SQUEEZE_NODE for node in model.graph.node),
        f"node {SQUEEZE_NODE} already exists",
    )

    squeeze = onnx.helper.make_node(
        "Squeeze",
        [DATA_TENSOR],
        [OUTPUT_TENSOR],
        name=SQUEEZE_NODE,
        axes=[2],
    )
    new_nodes = []
    for node in model.graph.node:
        if node.name == RESHAPE_NODE:
            new_nodes.append(squeeze)
        elif node.name not in REMOVED_NODES:
            copied_node = onnx.NodeProto()
            copied_node.CopyFrom(node)
            new_nodes.append(copied_node)
    del model.graph.node[:]
    model.graph.node.extend(new_nodes)
    onnx.checker.check_model(model)

    return {
        "source_opset": 11,
        "input_shape": input_shape,
        "output_shape": output_shape,
        "graph_inputs": [
            {"name": value.name, "shape": tensor_shape(model, value.name)}
            for value in model.graph.input
        ],
        "removed_nodes": [SHAPE_NODE, SLICE_NODE, CONCAT_NODE, RESHAPE_NODE],
        "added_node": {
            "name": SQUEEZE_NODE,
            "op_type": "Squeeze",
            "inputs": [DATA_TENSOR],
            "outputs": [OUTPUT_TENSOR],
            "axes": [2],
        },
        "intermediate_consumers_checked": True,
        "inference_run": False,
        "accuracy_validation_run": False,
        "production_assets_modified": False,
    }


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="source ONNX model; it is not modified")
    parser.add_argument("output", type=Path, help="new diagnostic ONNX model")
    parser.add_argument("--report", type=Path, required=True, help="JSON metadata report")
    parser.add_argument("--force", action="store_true", help="allow replacing diagnostic outputs")
    return parser.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    args = parse_args(argv)
    source = args.input
    output = args.output
    require(source.is_file(), f"input model does not exist: {source}")
    require(source.resolve() != output.resolve(), "input and output must be different files")
    for path in (output, args.report):
        if path.exists() and not args.force:
            raise ValueError(f"output already exists (use --force to replace it): {path}")

    model = onnx.load(str(source))
    report = validate_and_rewrite(model)
    output.parent.mkdir(parents=True, exist_ok=True)
    args.report.parent.mkdir(parents=True, exist_ok=True)
    onnx.save_model(model, str(output))
    report.update(
        {
            "mode": "diagnostic_rewrite",
            "input": str(source),
            "output": str(output),
            "input_sha256": sha256_of(source),
            "output_sha256": sha256_of(output),
            "output_bytes": output.stat().st_size,
        }
    )
    args.report.write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(json.dumps(report, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f"rewrite_shape_squeeze_probe: {error}", file=sys.stderr)
        raise SystemExit(1)
