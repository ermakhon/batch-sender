// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title BatchSender
/// @notice Disperses the same ETH amount to many recipients in one transaction.
interface IBatchSender {
    /// @notice Sends `amount` wei to every address in `addresses`.
    /// @dev msg.value must equal addresses.length * amount.
    function disperse(address[] calldata addresses, uint256 amount) external payable returns (uint256 total);

    /// @notice Returns the required msg.value for a batch.
    function previewTotal(uint256 count, uint256 amount) external pure returns (uint256);
}

/// @notice Equal-amount ETH batch sender with pause, accounting, and rescue controls.
contract BatchSender is IBatchSender {
    address public owner;
    bool public paused;
    uint256 private _locked = 1;

    mapping(address => uint256) public totalSent;
    mapping(address => uint256) public totalReceived;
    mapping(address => uint256) public lastSentAt;

    uint256 public totalVolume;
    uint256 public totalBatches;
    uint256 public totalRecipients;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event Paused(address indexed account);
    event Unpaused(address indexed account);
    event Dispersed(address indexed sender, uint256 indexed count, uint256 amount, uint256 total);
    event Withdrawal(address indexed to, uint256 amount);

    error NotOwner();
    error ContractPaused();
    error EmptyBatch();
    error ZeroAmount();
    error ZeroAddress();
    error TotalMismatch(uint256 expected, uint256 actual);
    error TransferFailed(address recipient);
    error WithdrawFailed();
    error Reentrancy();
    error NoChange();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    modifier whenNotPaused() {
        if (paused) revert ContractPaused();
        _;
    }

    modifier nonReentrant() {
        if (_locked != 1) revert Reentrancy();
        _locked = 2;
        _;
        _locked = 1;
    }

    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    receive() external payable {}

    /// @inheritdoc IBatchSender
    function disperse(address[] calldata addresses, uint256 amount)
        external
        payable
        whenNotPaused
        nonReentrant
        returns (uint256 total)
    {
        uint256 count = addresses.length;
        if (count == 0) revert EmptyBatch();
        if (amount == 0) revert ZeroAmount();

        total = count * amount;
        if (msg.value != total) revert TotalMismatch(total, msg.value);

        totalSent[msg.sender] += total;
        totalVolume += total;
        totalBatches += 1;
        totalRecipients += count;

        for (uint256 i = 0; i < count; i++) {
            address recipient = addresses[i];
            if (recipient == address(0)) revert ZeroAddress();

            totalReceived[recipient] += amount;
            lastSentAt[recipient] = block.timestamp;

            (bool ok, ) = payable(recipient).call{value: amount}("");
            if (!ok) revert TransferFailed(recipient);
        }

        emit Dispersed(msg.sender, count, amount, total);
    }

    /// @inheritdoc IBatchSender
    function previewTotal(uint256 count, uint256 amount) public pure returns (uint256) {
        if (count == 0) revert EmptyBatch();
        if (amount == 0) revert ZeroAmount();
        return count * amount;
    }

    /// @notice Preview for an address array; checks zero addresses and length.
    function previewDisperse(address[] calldata addresses, uint256 amount) external pure returns (uint256 total) {
        uint256 count = addresses.length;
        if (count == 0) revert EmptyBatch();
        if (amount == 0) revert ZeroAmount();
        for (uint256 i = 0; i < count; i++) {
            if (addresses[i] == address(0)) revert ZeroAddress();
        }
        total = count * amount;
    }

    /// @notice Pause or unpause dispersal.
    function setPaused(bool nextPaused) external onlyOwner {
        if (paused == nextPaused) revert NoChange();
        paused = nextPaused;
        if (nextPaused) {
            emit Paused(msg.sender);
        } else {
            emit Unpaused(msg.sender);
        }
    }

    /// @notice Transfer contract ownership.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        address previous = owner;
        owner = newOwner;
        emit OwnershipTransferred(previous, newOwner);
    }

    /// @notice Rescue ETH sent directly to the contract.
    function withdraw(address payable to, uint256 amount) external onlyOwner nonReentrant {
        if (to == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroAmount();
        (bool ok, ) = to.call{value: amount}("");
        if (!ok) revert WithdrawFailed();
        emit Withdrawal(to, amount);
    }

    /// @notice Rescue the full contract balance.
    function withdrawAll(address payable to) external onlyOwner nonReentrant {
        if (to == address(0)) revert ZeroAddress();
        uint256 amount = address(this).balance;
        if (amount == 0) revert ZeroAmount();
        (bool ok, ) = to.call{value: amount}("");
        if (!ok) revert WithdrawFailed();
        emit Withdrawal(to, amount);
    }

    /// @notice Returns accounting values for an account.
    function stats(address account)
        external
        view
        returns (
            uint256 sent,
            uint256 received,
            uint256 lastAt,
            uint256 batches,
            uint256 recipients,
            uint256 volume
        )
    {
        return (
            totalSent[account],
            totalReceived[account],
            lastSentAt[account],
            totalBatches,
            totalRecipients,
            totalVolume
        );
    }

    /// @notice Current ETH balance held by the contract.
    function contractBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
