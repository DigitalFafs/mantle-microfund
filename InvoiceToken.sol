
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
  Minimal, secure ERC20 implementation using best-practices:
  - Emits standard events
  - approve/increase/decrease helpers to avoid race conditions
  - prevents transfer to zero address
  - uses Solidity 0.8.x checked arithmetic
  This is intentionally self-contained so Remix won't need external imports.
*/

contract InvoiceToken {
    string public name = "InvoiceToken";
    string public symbol = "IVT";
    uint8 public immutable decimals = 18;
    uint256 private _totalSupply;
    address public owner;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner_, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "InvoiceToken: caller not owner");
        _;
    }

    constructor(uint256 initialSupply) {
        owner = msg.sender;
        _mint(msg.sender, initialSupply);
    }

    // --- Ownership ---
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "InvoiceToken: zero owner");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    // --- ERC20 core ---
    function totalSupply() external view returns (uint256) { return _totalSupply; }
    function balanceOf(address account) external view returns (uint256) { return _balances[account]; }
    function allowance(address holder, address spender) external view returns (uint256) {
        return _allowances[holder][spender];
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "InvoiceToken: allowance too low");
        _approve(from, msg.sender, currentAllowance - amount);
        _transfer(from, to, amount);
        return true;
    }

    // safer helper patterns to avoid approve race conditions
    function increaseAllowance(address spender, uint256 addedValue) external returns (bool) {
        _approve(msg.sender, spender, _allowances[msg.sender][spender] + addedValue);
        return true;
    }

    function decreaseAllowance(address spender, uint256 subtractedValue) external returns (bool) {
        uint256 current = _allowances[msg.sender][spender];
        require(current >= subtractedValue, "InvoiceToken: decreased below zero");
        _approve(msg.sender, spender, current - subtractedValue);
        return true;
    }

    // --- Internal operations ---
    function _transfer(address from, address to, uint256 amount) internal {
        require(to != address(0), "InvoiceToken: transfer to zero");
        uint256 fromBal = _balances[from];
        require(fromBal >= amount, "InvoiceToken: balance too low");
        unchecked { // safe because checked above
            _balances[from] = fromBal - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "InvoiceToken: mint to zero");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _approve(address owner_, address spender, uint256 amount) internal {
        require(spender != address(0), "InvoiceToken: approve zero");
        require(owner_ != address(0), "InvoiceToken: approve from zero");
        _allowances[owner_][spender] = amount;
        emit Approval(owner_, spender, amount);
    }

    // owner-only mint helper for demo (disable or secure in production)
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}