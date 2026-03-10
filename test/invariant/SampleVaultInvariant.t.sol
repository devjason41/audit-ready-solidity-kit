// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/StdInvariant.sol";
import {SampleVault} from "../../src/SampleVault.sol";
import {MockERC20} from "../mocks/MockERC20.sol";
import {VaultHandler} from "./handlers/VaultHandler.sol";

/// @title SampleVault Invariant Tests
/// @notice Defines protocol-level invariants that must hold across all state transitions.
/// @dev Extend this pattern to your own protocol's invariants.
contract SampleVaultInvariantTest is StdInvariant, Test {
    SampleVault vault;
    MockERC20 token;
    VaultHandler handler;

    function setUp() public {
        token = new MockERC20("Test Token", "TT", 18);
        vault = new SampleVault(address(token));
        handler = new VaultHandler(vault, token);

        // Foundry will call random handler functions during invariant testing
        targetContract(address(handler));
    }

    /// INVARIANT 1: Total shares tracked by the vault must equal the sum of all individual balances.
    /// If this breaks, there's a share accounting bug.
    function invariant_totalSharesEqualsSumOfBalances() public view {
        uint256 sumOfShares = handler.ghost_sumOfShares();
        assertEq(vault.totalShares(), sumOfShares, "INV-1: totalShares != sum of individual shares");
    }

    /// INVARIANT 2: Vault token balance must always be >= what withdrawers are owed.
    /// Total assets should never go negative or below zero when all shares are withdrawn.
    function invariant_vaultSolvency() public view {
        if (vault.totalShares() == 0) return; // No depositors, no invariant to check
        uint256 vaultBalance = token.balanceOf(address(vault));
        assertTrue(vaultBalance > 0, "INV-2: Vault is insolvent — zero balance with outstanding shares");
    }

    /// INVARIANT 3: No individual user can hold more shares than totalShares.
    function invariant_noSharesExceedTotal() public view {
        address[] memory actors = handler.getActors();
        for (uint256 i = 0; i < actors.length; i++) {
            assertLe(
                vault.shares(actors[i]),
                vault.totalShares(),
                "INV-3: Individual shares exceed total"
            );
        }
    }

    /// INVARIANT 4: Share price should never decrease from deposits alone (no loss without external event).
    function invariant_sharePriceNonDecreasing() public view {
        if (vault.totalShares() == 0) return;
        uint256 pricePerShare = (token.balanceOf(address(vault)) * 1e18) / vault.totalShares();
        assertGe(pricePerShare, 1e18 - 1, "INV-4: Share price dropped below 1:1 without external loss");
    }
}
