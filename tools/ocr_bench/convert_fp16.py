#!/usr/bin/env python3
"""Convert an ONNX FP32 graph to FP16 for the lot 613 diagnostic.

PaddleSlim is not the FP16 conversion tool for this benchmark. It is
used for quantization workflows such as INT8 PTQ/QAT. This script uses
ONNX Converter Common's convert_float_to_float16 directly.

--io-types fp32 is the safe/default mode: keep_io_types=True preserves
FP32 graph inputs and outputs while converting internal tensors to FP16.
--io-types fp16 is an explicit diagnostic control: keep_io_types=False
also converts graph inputs and outputs to FP16.

Plain FP16 conversion does not require calibration samples. Accuracy
validation with real samples remains a separate required gate.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import sys
from typing import Any, Dict, List, Optional

import onnx
from onnxconverter_common.float16 import convert_float_to_float16


IO_TYPE_NAMES = {
    "fp32": onnx.TensorProto.FLOAT,
    "fp16": onnx.TensorProto.FLOAT16,
}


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


def io_types(model: onnx.ModelProto) -> List[Dict[str, Any]]:
    result: List[Dict[str, Any]] = []
    groups = (("input", model.graph.input), ("output", model.graph.output))
    for kind, values in groups:
        for value in values:
            elem_type = value.type.tensor_type.elem_type
            result.append(
                {
                    "kind": kind,
                    "name": value.name,
                    "elem_type": elem_type,
                    "type": type_name(elem_type),
                }
            )
    return result


def require_io_types(
    model: onnx.ModelProto, expected: int, label: str
) -> None:
    actual = io_types(model)
    if not actual:
        raise ValueError(f"{label} graph has no inputs or outputs")
    wrong = [item for item in actual if item["elem_type"] != expected]
    if wrong:
        raise ValueError(
            f"{label} graph I/O must all be {type_name(expected)}: {wrong}"
        )


def write_report(path: Optional[Path], report: Dict[str, Any]) -> None:
    text = json.dumps(report, indent=2, sort_keys=True) + "\n"
    if path is not None:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
    print(json.dumps(report, sort_keys=True))


def inspect_model(args: argparse.Namespace) -> None:
    source = args.input
    if not source.is_file():
        raise ValueError(f"input model does not exist: {source}")
    if args.output is not None:
        raise ValueError("--inspect-only does not take an output model")
    model = onnx.load(str(source))
    if args.expect_io_types is not None:
        require_io_types(model, IO_TYPE_NAMES[args.expect_io_types], "input")
    write_report(
        args.report,
        {
            "mode": "inspect",
            "input": str(source),
            "input_sha256": sha256_of(source),
            "input_bytes": source.stat().st_size,
            "io_types": io_types(model),
            "expected_io_types": args.expect_io_types,
            "paddleslim": "not_used",
        },
    )


def convert_model(args: argparse.Namespace) -> None:
    if args.output is None:
        raise ValueError("an output model is required unless --inspect-only is used")
    if args.expect_io_types is not None:
        raise ValueError("--expect-io-types is only valid with --inspect-only")
    source = args.input
    output = args.output
    if not source.is_file():
        raise ValueError(f"input model does not exist: {source}")
    if output.exists() and not args.force:
        raise ValueError(f"output already exists (use --force to replace it): {output}")

    model = onnx.load(str(source))
    onnx.checker.check_model(model)
    keep_io_types = args.io_types == "fp32"
    converted = convert_float_to_float16(model, keep_io_types=keep_io_types)
    require_io_types(converted, IO_TYPE_NAMES[args.io_types], args.io_types)
    onnx.checker.check_model(converted)
    output.parent.mkdir(parents=True, exist_ok=True)
    onnx.save_model(converted, str(output))
    write_report(
        args.report,
        {
            "mode": "convert",
            "input": str(source),
            "output": str(output),
            "input_sha256": sha256_of(source),
            "output_sha256": sha256_of(output),
            "output_bytes": output.stat().st_size,
            "keep_io_types": keep_io_types,
            "io_types": io_types(converted),
            "converter": "onnxconverter_common.float16.convert_float_to_float16",
            "paddleslim": "not_used",
        },
    )


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="source FP32 ONNX model")
    parser.add_argument("output", type=Path, nargs="?", help="converted ONNX model")
    parser.add_argument(
        "--io-types",
        choices=("fp32", "fp16"),
        default="fp32",
        help="FP32 boundaries (safe) or FP16 boundaries (diagnostic control)",
    )
    parser.add_argument(
        "--expect-io-types",
        choices=("fp32", "fp16"),
        help="also require these boundary types when inspecting a model",
    )
    parser.add_argument(
        "--inspect-only",
        action="store_true",
        help="report graph I/O types without converting or writing a model",
    )
    parser.add_argument(
        "--force", action="store_true", help="allow replacing an existing output"
    )
    parser.add_argument("--report", type=Path, help="write a JSON metadata report")
    return parser.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    args = parse_args(argv)
    if args.inspect_only:
        inspect_model(args)
    else:
        convert_model(args)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"convert_fp16: {error}", file=sys.stderr)
        sys.exit(1)
