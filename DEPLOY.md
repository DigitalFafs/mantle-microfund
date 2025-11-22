# Deployment Guide

## 1. InvoiceToken
- **Constructor Args**: `initialSupply` (e.g., `1000000000000000000000` = 1000 tokens).
- **Deployed At**: `0x6f83D7f8937D7Ed734C6664E11ae3352901A5dc9`

## 2. YieldVault
- **Constructor Args**:
  - `tokenAddress`: `0x6f83D7f8937D7Ed734C6664E11ae3352901A5dc9`
  - `initialRateScaled`: `100000000000000000` (10% APY)
- **Deployed At**: `0x43f81c7Cade8A29004F4C8033040100D00DcEd2B`

## 3. Attestation
- **No Constructor Args** (deploy directly).
- **Deployed At**: `0xAa878ca18FEE75C9674a6C545671042282eC5d3C`

## Test Transactions
- **Attestation**:
  - `createAttestation(1, "ipfs://demo")` → [Tx Hash](#)
  - `verifyAttestation(1)` → Returns `true`
- **YieldVault**:
  - `deposit(100)` → [Tx Hash](#)
  - `withdraw()` → Returns principal + yield.

---
