# BatchSender notes

## Storage layout

- `owner`, `paused`, and `_locked` share the first slots.
- `totalSent`, `totalReceived`, and `lastSentAt` are keyed by address.
- `totalVolume`, `totalBatches`, and `totalRecipients` are global counters.
- Each recipient write touches a cold mapping slot on first use.

## Gas notes

- Base cost: one payable call plus one storage write per recipient.
- Warm duplicate recipients cost less after the first write.
- Zero-address and total checks run before the transfer loop.
- `previewDisperse` is a view helper and does not touch storage.

## Transfer behavior

- `disperse` reverts atomically if any recipient rejects ETH.
- A contract recipient must accept ETH or the whole batch reverts.
- `msg.value` must match exactly; overpayment and underpayment both revert.
- Duplicate addresses are allowed and receive the amount per entry.

## Admin surface

- `setPaused` blocks new dispersals but does not affect withdrawals.
- `transferOwnership` rejects the zero address.
- `withdraw` and `withdrawAll` rescue ETH sent directly to the contract.
- `stats` returns sender, receiver, and global counters.

## Deployment checklist

- Compile with solc `^0.8.20` and inspect the generated ABI.
- Confirm the constructor owner is the intended admin address.
- Run a small mainnet-fork batch with two recipients.
- Check that the treasury can call `withdrawAll` for stray ETH.
- Publish the ABI and bytecode from the same compiler version.
- Record the deployed address and compiler settings in the release notes.

## Known limits

- Contract recipients need enough gas to accept ETH.
- Very large batches can exceed the block gas limit.
- Duplicate recipients each receive a separate transfer.
