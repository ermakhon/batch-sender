#!/usr/bin/env python3
'''Compile BatchSender.sol with solc and write ABI/bytecode artifacts.'''

from __future__ import annotations

import argparse
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'BatchSender.sol'


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description='Compile BatchSender.sol')
    parser.add_argument('--solc', default='solc', help='solc binary name or path')
    parser.add_argument('--out', type=pathlib.Path, default=ROOT / 'build')
    parser.add_argument('--optimize', action='store_true')
    parser.add_argument('--check', action='store_true')
    return parser.parse_args(argv)


def compile_contract(args: argparse.Namespace) -> int:
    if shutil.which(args.solc) is None and not pathlib.Path(args.solc).exists():
        print(f'solc not found: {args.solc}', file=sys.stderr)
        return 3
    if args.check:
        with tempfile.TemporaryDirectory() as tmp:
            return run_solc(args, pathlib.Path(tmp))
    args.out.mkdir(parents=True, exist_ok=True)
    return run_solc(args, args.out)


def run_solc(args: argparse.Namespace, outdir: pathlib.Path) -> int:
    command = [args.solc, '--bin', '--abi', '--output-dir', str(outdir)]
    if args.optimize:
        command.append('--optimize')
    command.append(str(SOURCE))
    proc = subprocess.run(command, capture_output=True, text=True)
    if proc.returncode != 0:
        sys.stderr.write(proc.stderr)
        return 3
    if args.check:
        print('ok: BatchSender.sol compiles')
        return 0
    for suffix in ('abi', 'bin'):
        artifact = outdir / ('BatchSender.' + suffix)
        print(f'wrote {artifact}')
    return 0


def main(argv: list[str] | None = None) -> int:
    return compile_contract(parse_args(argv))


if __name__ == '__main__':
    raise SystemExit(main())
