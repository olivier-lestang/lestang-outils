#!/usr/bin/env python3
"""Compare original and Squeeze-rewritten ONNX models on CPU.

The comparison uses one deterministic synthetic input and writes only JSON
metrics. It does not write model outputs, recognized text, or production assets.
Exact equality is required by default. Optional absolute and relative
tolerances must be supplied together and are reported explicitly.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--original", type=Path, required=True)
    parser.add_argument("--rewritten", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--batch", type=int, default=1)
    parser.add_argument("--height", type=int, default=48)
    parser.add_argument("--width", type=int, default=320)
    parser.add_argument("--abs-tol", type=float)
    parser.add_argument("--rel-tol", type=float)
    parser.add_argument("--force", action="store_true")
    return parser.parse_args(argv)


def compare_output(expected: Any, actual: Any, np: Any) -> Dict[str, Any]:
    if expected.shape != actual.shape or expected.dtype != actual.dtype:
        return {
            "shape_match": False,
            "dtype_match": False,
            "exact": False,
            "comparison_ok": False,
        }

    expected64 = expected.astype(np.float64)
    actual64 = actual.astype(np.float64)
    difference = np.abs(expected64 - actual64)
    finite_difference = bool(np.all(np.isfinite(difference)))
    max_abs_diff = float(np.max(difference)) if finite_difference and difference.size else None

    denominator = np.maximum(np.abs(expected64), np.abs(actual64))
    relative = np.full(difference.shape, np.inf, dtype=np.float64)
    np.divide(difference, denominator, out=relative, where=denominator > 0)
    relative[(denominator == 0) & (difference == 0)] = 0
    finite_relative = bool(np.all(np.isfinite(relative)))
    max_rel_diff = float(np.max(relative)) if finite_relative and relative.size else None

    both_nan = np.isnan(expected) & np.isnan(actual)
    equal = (expected == actual) | both_nan
    different_elements = int(expected.size - np.count_nonzero(equal))
    exact = bool(np.array_equal(expected, actual, equal_nan=True))
    return {
        "shape_match": True,
        "dtype_match": True,
        "shape": list(actual.shape),
        "dtype": str(actual.dtype),
        "elements": int(actual.size),
        "exact": exact,
        "different_elements": different_elements,
        "finite_differences": finite_difference,
        "max_abs_diff": max_abs_diff,
        "max_rel_diff": max_rel_diff,
    }


def main(argv: Optional[List[str]] = None) -> int:
    args = parse_args(argv)
    try:
        import numpy as np
        import onnxruntime as ort
    except ImportError as error:
        raise ValueError(
            "numpy and onnxruntime must already be available; no package was installed"
        ) from error

    for name in ("batch", "height", "width"):
        if getattr(args, name) <= 0:
            raise ValueError(f"{name} must be positive")
    if (args.abs_tol is None) != (args.rel_tol is None):
        raise ValueError("both --abs-tol and --rel-tol are required together")
    for name in ("abs_tol", "rel_tol"):
        value = getattr(args, name)
        if value is not None and (not math.isfinite(value) or value < 0):
            raise ValueError(f"{name} must be finite and nonnegative")
    if args.original.resolve() == args.rewritten.resolve():
        raise ValueError("original and rewritten models must be different files")
    for path in (args.original, args.rewritten):
        if not path.is_file():
            raise ValueError(f"model does not exist: {path}")
    if args.report.exists() and not args.force:
        raise ValueError(f"report already exists (use --force to replace it): {args.report}")

    shape = [args.batch, 3, args.height, args.width]
    element_count = math.prod(shape)
    if element_count > 100_000_000:
        raise ValueError("synthetic input is too large")
    input_data = np.linspace(-1.0, 1.0, num=element_count).astype(np.float32).reshape(shape)

    session_options = ort.SessionOptions()
    session_options.intra_op_num_threads = 1
    sessions = [
        ort.InferenceSession(
            str(path), sess_options=session_options, providers=["CPUExecutionProvider"]
        )
        for path in (args.original, args.rewritten)
    ]
    input_names = [[item.name for item in session.get_inputs()] for session in sessions]
    output_names = [[item.name for item in session.get_outputs()] for session in sessions]
    if any(len(names) != 1 for names in input_names):
        raise ValueError("A/B comparison requires exactly one input per model")
    if input_names[0] != input_names[1] or output_names[0] != output_names[1]:
        raise ValueError("original and rewritten model interfaces differ")

    feed = {input_names[0][0]: input_data}
    expected_outputs = sessions[0].run(output_names[0], feed)
    actual_outputs = sessions[1].run(output_names[1], feed)
    if len(expected_outputs) != len(actual_outputs):
        raise ValueError("original and rewritten output counts differ")

    output_metrics = [
        compare_output(expected, actual, np)
        for expected, actual in zip(expected_outputs, actual_outputs)
    ]
    exact = all(item.get("exact", False) for item in output_metrics)
    if args.abs_tol is None:
        comparison_ok = exact
        tolerance_mode = "exact"
    else:
        comparison_ok = all(
            item.get("shape_match", False)
            and item.get("dtype_match", False)
            and bool(
                np.allclose(
                    expected,
                    actual,
                    rtol=args.rel_tol,
                    atol=args.abs_tol,
                    equal_nan=True,
                )
            )
            for item, expected, actual in zip(
                output_metrics, expected_outputs, actual_outputs
            )
        )
        tolerance_mode = "absolute_and_relative"

    report: Dict[str, Any] = {
        "mode": "diagnostic_ab_compare",
        "provider": "CPUExecutionProvider",
        "original": str(args.original),
        "rewritten": str(args.rewritten),
        "original_sha256": sha256_of(args.original),
        "rewritten_sha256": sha256_of(args.rewritten),
        "input_name": input_names[0][0],
        "input_shape": shape,
        "input_element_type": "FLOAT",
        "output_names": output_names[0],
        "outputs": output_metrics,
        "exact": exact,
        "tolerance_mode": tolerance_mode,
        "abs_tol": args.abs_tol,
        "rel_tol": args.rel_tol,
        "comparison_ok": comparison_ok,
        "inference_run": True,
        "accuracy_validation_run": False,
        "production_assets_modified": False,
    }
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(json.dumps(report, ensure_ascii=False))
    return 0 if comparison_ok else 8


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f"compare_shape_squeeze: {error}", file=sys.stderr)
        raise SystemExit(1)
