# batch-sender

Equal-amount ETH batch sender. One payable call fans out `amount` wei to every address and checks `msg.value == addresses.length * amount`.

## Quick start

```sh
python scripts/compile_abi.py --out build --optimize
```

```solidity
BatchSender sender = BatchSender(0x...);
uint256 total = sender.disperse{value: 0.3 ether}(recipients, 0.01 ether);
```

## Compile helper flags

| Flag | Default | Purpose |
| --- | --- | --- |
| `--solc` | `solc` | Path or name of the solc binary |
| `--out` | `build` | Output directory for `.abi` and `.bin` |
| `--optimize` | off | Pass `--optimize` to solc |
| `--check` | off | Compile to a temp dir and exit |

## Contract arguments

| Argument | Type | Notes |
| --- | --- | --- |
| `addresses` | `address[]` | Must be non-empty; zero addresses revert |
| `amount` | `uint256` | Wei per recipient; zero reverts |
| `msg.value` | `uint256` | Must equal `addresses.length * amount` |

Exit codes from `scripts/compile_abi.py`:

| Code | Meaning |
| --- | --- |
| `0` | Contract compiled |
| `2` | Bad command line |
| `3` | `solc` missing or compilation failed |

## Sample run

```text
$ python scripts/compile_abi.py --out build --optimize
wrote build/BatchSender.abi
wrote build/BatchSender.bin
```

A reverted batch returns `TotalMismatch(expected, actual)` before any transfer.

## Tests and checks

```sh
python scripts/compile_abi.py --check
solc --bin --abi BatchSender.sol
```

The contract is self-contained: no imports, no external libraries, solc `^0.8.20`.

## Storage map

`totalSent`, `totalReceived`, and `lastSentAt` are public mappings. `stats(address)` returns the pair plus global batch counters.
