#!/usr/bin/env python3
"""Dump metadata for selected ONNX nodes without running inference."""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional

import onnx
from onnx import numpy_helper


DEFAULT_NODES = ["Slice.2", "Concat.2"]
INTEGER_TYPES = {
    onnx.TensorProto.INT64,
    onnx.TensorProto.INT32,
    onnx.TensorProto.INT16,
    onnx.TensorProto.INT8,
    onnx.TensorProto.UINT64,
    onnx.TensorProto.UINT32,
    onnx.TensorProto.UINT16,
    onnx.TensorProto.UINT8,
    onnx.TensorProto.BOOL,
}
MAX_INTEGER_VALUES = 256


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def type_name(elem_type: int) -> str:
    try:
        return onnx.TensorProto.DataType.Name(elem_type)
    except (KeyError, ValueError):
        return str(elem_type)


def shape_of_value(value: onnx.ValueInfoProto) -> List[Any]:
    if not value.type.HasField("tensor_type"):
        return []
    result: List[Any] = []
    for dim in value.type.tensor_type.shape.dim:
        if dim.HasField("dim_value"):
            result.append(dim.dim_value)
        elif dim.HasField("dim_param"):
            result.append(dim.dim_param)
        else:
            result.append(None)
    return result


def value_metadata(value: onnx.ValueInfoProto) -> Dict[str, Any]:
    tensor_type = value.type.tensor_type
    return {
        "name": value.name,
        "type": type_name(tensor_type.elem_type),
        "shape": shape_of_value(value),
    }


def initializer_metadata(initializer: onnx.TensorProto) -> Dict[str, Any]:
    result: Dict[str, Any] = {
        "name": initializer.name,
        "type": type_name(initializer.data_type),
        "shape": list(initializer.dims),
    }
    if initializer.data_type not in INTEGER_TYPES:
        result["values"] = "omitted_non_integer"
        return result
    element_count = 1
    for dimension in initializer.dims:
        element_count *= dimension
    if element_count > MAX_INTEGER_VALUES:
        result["values"] = "omitted_too_large"
        return result
    array = numpy_helper.to_array(initializer)
    result["values"] = array.tolist()
    return result


def attribute_value(value: Any) -> Any:
    if isinstance(value, bytes):
        return {"hex": value.hex()}
    if isinstance(value, onnx.TensorProto):
        return initializer_metadata(value)
    if isinstance(value, onnx.GraphProto):
        return {"graph": "omitted"}
    if isinstance(value, (list, tuple)):
        return [attribute_value(item) for item in value]
    if value is None or isinstance(value, (bool, int, float, str)):
        return value
    return str(value)


def dump_model(
    path: Path, requested_nodes: List[str], producer_tensors: List[str]
) -> Dict[str, Any]:
    model = onnx.load(str(path))
    values: Dict[str, Dict[str, Any]] = {}
    for group in (model.graph.input, model.graph.output, model.graph.value_info):
        for value in group:
            values[value.name] = value_metadata(value)
    initializers = {initializer.name: initializer for initializer in model.graph.initializer}
    for name, initializer in initializers.items():
        if name not in values:
            values[name] = initializer_metadata(initializer)

    dumped_nodes: List[Dict[str, Any]] = []
    selected_node_indices: List[int] = []

    for name in requested_nodes:
        matches = [
            index for index, node in enumerate(model.graph.node) if node.name == name
        ]
        if not matches:
            dumped_nodes.append({"name": name, "status": "not_found"})
        selected_node_indices.extend(matches)

    for tensor_name in producer_tensors:
        matches = [
            index
            for index, node in enumerate(model.graph.node)
            if tensor_name in node.output
        ]
        if not matches:
            dumped_nodes.append({"name": tensor_name, "status": "tensor_not_found"})
        selected_node_indices.extend(matches)

    for index in dict.fromkeys(selected_node_indices):
        node = model.graph.node[index]
        inputs = []
        for input_name in node.input:
            item: Dict[str, Any] = {
                "name": input_name,
                "tensor": values.get(input_name),
            }
            initializer = initializers.get(input_name)
            if initializer is not None:
                item["initializer"] = initializer_metadata(initializer)
            inputs.append(item)
        dumped_nodes.append(
            {
                "name": node.name,
                "status": "found",
                "domain": node.domain,
                "op_type": node.op_type,
                "inputs": inputs,
                "outputs": [
                    {"name": output_name, "tensor": values.get(output_name)}
                    for output_name in node.output
                ],
                "attributes": {
                    attribute.name: attribute_value(onnx.helper.get_attribute_value(attribute))
                    for attribute in node.attribute
                },
            }
        )

    return {
        "model": str(path),
        "sha256": sha256_of(path),
        "opset_imports": [
            {"domain": item.domain, "version": item.version}
            for item in model.opset_import
        ],
        "nodes": dumped_nodes,
    }


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("models", nargs="+", type=Path, help="ONNX models to inspect")
    parser.add_argument("--nodes", nargs="+", default=DEFAULT_NODES, help="node names to dump")
    parser.add_argument(
        "--producer-of",
        nargs="+",
        default=[],
        metavar="TENSOR",
        help="tensor names whose producer nodes should also be dumped",
    )
    parser.add_argument("--output", type=Path, required=True, help="JSON report to write")
    parser.add_argument("--force", action="store_true", help="allow replacing an existing report")
    return parser.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    args = parse_args(argv)
    if args.output.exists() and not args.force:
        raise ValueError(f"output already exists (use --force to replace it): {args.output}")
    reports = [
        dump_model(path, args.nodes, args.producer_of) for path in args.models
    ]
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps({"models": reports}, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(json.dumps({"output": str(args.output), "models": len(reports)}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f"dump_nodes: {error}", file=sys.stderr)
        raise SystemExit(1)
