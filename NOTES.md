# BatchSender notes

## Storage layout

- `owner`, `paused`, and `_locked` share the first slots.
- `totalSent`, `totalReceived`, and `lastSentAt` are keyed by address.
- `totalVolume`, `totalBatches`, and `totalRecipients` are global counters.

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
