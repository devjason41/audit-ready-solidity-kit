# audit-ready-solidity-kit

Production-grade audit infrastructure for Solidity protocols. Drop into any Foundry project to get invariant tests, fuzz tests, static analysis, and CI — in 48 hours.

## What's Inside

```
├── src/                    # Sample vault contract (ERC4626-style)
├── test/
│   ├── SampleVault.t.sol   # Unit tests
│   ├── fuzz/               # Property-based fuzz tests
│   ├── invariant/          # Protocol-level invariant tests
│   │   └── handlers/       # Handler contracts for stateful fuzzing
│   └── mocks/              # Mock contracts
├── slither.config.json     # Static analysis configuration
├── .github/workflows/      # CI pipeline (build, test, fuzz, invariant, slither)
├── REPORT_TEMPLATE.md      # Structured audit report template
└── SERVICE.md              # What I can do for your protocol
```

## Quick Start

```bash
git clone https://github.com/devjason41/audit-ready-solidity-kit.git
cd audit-ready-solidity-kit
forge install
forge build
forge test -vvv
```

## Test Categories

### Unit Tests
Standard assertion-based tests for individual functions.

```bash
forge test --match-path "test/SampleVault.t.sol" -vvv
```

### Fuzz Tests
Property-based tests with 10,000 random inputs per function. Catches edge cases that unit tests miss.

```bash
forge test --match-path "test/fuzz/*" -vvv
```

Key properties tested:
- Deposit → withdraw round-trip returns same amount (±1 wei rounding)
- Preview functions match actual execution
- Share price never decreases from deposits alone

### Invariant Tests
Protocol-level invariants tested across random sequences of operations. Uses handler contracts for controlled state exploration.

```bash
forge test --match-path "test/invariant/*" -vvv
```

Invariants enforced:
- **INV-1:** `totalShares == Σ shares[user]` (share accounting integrity)
- **INV-2:** Vault always solvent when shares outstanding
- **INV-3:** No user holds more shares than total supply
- **INV-4:** Share price never decreases from deposits alone

### Static Analysis

```bash
slither . --config-file slither.config.json
```

## CI Pipeline

The GitHub Actions workflow runs on every push and PR:
1. **Build** — compile with contract size output
2. **Unit Tests** — standard tests with verbose output
3. **Fuzz Tests** — property-based tests (10,000 runs default, 50,000 in CI)
4. **Invariant Tests** — stateful protocol invariant verification
5. **Gas Report** — per-function gas usage
6. **Slither** — static analysis, fails on high-severity findings

## Adapting to Your Protocol

1. Replace `src/SampleVault.sol` with your contracts
2. Define your protocol's invariants in `test/invariant/`
3. Write handler contracts that model valid user interactions
4. Add fuzz tests for key properties in `test/fuzz/`
5. Update `slither.config.json` paths and exclusions
6. Run `forge test` — fix anything that breaks

## Need This Installed in Your Repo?

See [SERVICE.md](./SERVICE.md) — I can set this up for your protocol in 48 hours.

## License

MIT
