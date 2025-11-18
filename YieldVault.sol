// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
  YieldVault:
  - Uses a minimal SafeERC20 style wrapper (checks return data)
  - Uses nonReentrant guard (simple implementation)
  - Uses scaled yield rate (1e18) to avoid truncation issues
  - withdraw() restricted to msg.sender (no one can withdraw for another)
  - emits events and uses checks-effects-interactions
*/

interface IERC20Minimal {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

library SafeERC20Minimal {
    function safeTransferFrom(IERC20Minimal token, address from, address to, uint256 amount) internal {
        bool ok = token.transferFrom(from, to, amount);
        require(ok, "SafeERC20: transferFrom failed");
    }
    function safeTransfer(IERC20Minimal token, address to, uint256 amount) internal {
        bool ok = token.transfer(to, amount);
        require(ok, "SafeERC20: transfer failed");
    }
}

abstract contract ReentrancyGuardMinimal {
    uint256 private _status;
    constructor() { _status = 1; } // 1 = not entered, 2 = entered

    modifier nonReentrant() {
        require(_status == 1, "ReentrancyGuard: reentrant call");
        _status = 2;
        _;
        _status = 1;
    }
}

abstract contract OwnableMinimal {
    address public owner;
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    modifier onlyOwner() { require(msg.sender == owner, "Ownable: not owner"); _; }
    constructor() { owner = msg.sender; }
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Ownable: zero");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
}

contract YieldVault is OwnableMinimal, ReentrancyGuardMinimal {
    using SafeERC20Minimal for IERC20Minimal;

    IERC20Minimal public immutable invoiceToken;
    mapping(address => uint256) public deposits;
    mapping(address => uint256) public depositTimestamps;

    // scaled by 1e18. Example: 10% = 10e16? We'll use 10e16 for 10%?
    // To avoid confusion: represent rate as percent * 1e16 (so 10% = 10 * 1e16 = 1e17)
    // But simpler: store rate as parts-per-1e18, so 10% = 0.10 * 1e18 = 0.1e18 = 100000000000000000
    // We'll document and use RATE_SCALE = 1e18.
    uint256 public constant RATE_SCALE = 1e18;
    uint256 public yieldRatePerYear; // scaled by 1e18 (e.g., 10% => 0.10*1e18 = 100000000000000000)

    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 principal, uint256 yieldAmount);
    event YieldRateUpdated(uint256 newRateScaled);

    constructor(address tokenAddress, uint256 initialRateScaled) {
        require(tokenAddress != address(0), "YieldVault: zero token");
        invoiceToken = IERC20Minimal(tokenAddress);
        yieldRatePerYear = initialRateScaled;
    }

    // deposit tokens into vault
    function deposit(uint256 amount) external {
        require(amount > 0, "YieldVault: zero deposit");
        SafeERC20Minimal.safeTransferFrom(invoiceToken, msg.sender, address(this), amount);

        // update state - checks-effects-interactions pattern
        deposits[msg.sender] += amount;
        depositTimestamps[msg.sender] = block.timestamp;

        emit Deposited(msg.sender, amount);
    }

    // withdraw principal + yield for caller only
    function withdraw() external nonReentrant {
        uint256 principal = deposits[msg.sender];
        require(principal > 0, "YieldVault: no deposit");

        uint256 start = depositTimestamps[msg.sender];
        require(start > 0, "YieldVault: timestamp zero");

        // effects
        deposits[msg.sender] = 0;
        depositTimestamps[msg.sender] = 0;

        // calculate yield: principal * rate * timeElapsed / (RATE_SCALE * secondsPerYear)
        uint256 timeElapsed = block.timestamp - start; // in seconds
        uint256 secondsPerYear = 365 days;

        // compute numerator/principal * rate * timeElapsed
        // Do multiplication in this order to reduce precision loss and avoid overflow (Solidity 0.8 checks)
        uint256 numerator = principal * yieldRatePerYear;
        uint256 yieldAmount = (numerator * timeElapsed) / (RATE_SCALE * secondsPerYear);

        // interactions
        SafeERC20Minimal.safeTransfer(invoiceToken, msg.sender, principal + yieldAmount);

        emit Withdrawn(msg.sender, principal, yieldAmount);
    }

    // owner-only setter for scaled rate
    function setYieldRateScaled(uint256 newRateScaled) external onlyOwner {
        // newRateScaled is scaled by 1e18 (RATE_SCALE)
        yieldRatePerYear = newRateScaled;
        emit YieldRateUpdated(newRateScaled);
    }

    // helper: compute current accrued yield for a user (view)
    function viewAccruedYield(address user) external view returns (uint256) {
        uint256 principal = deposits[user];
        if (principal == 0) return 0;
        uint256 start = depositTimestamps[user];
        if (start == 0) return 0;
        uint256 timeElapsed = block.timestamp - start;
        uint256 numerator = principal * yieldRatePerYear;
        uint256 secondsPerYear = 365 days;
        uint256 yieldAmount = (numerator * timeElapsed) / (RATE_SCALE * secondsPerYear);
        return yieldAmount;
    }
}