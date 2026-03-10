// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SampleVault} from "../../src/SampleVault.sol";
import {MockERC20} from "../mocks/MockERC20.sol";

/// @title SampleVault Fuzz Tests
/// @notice Property-based tests using random inputs to catch edge cases.
/// @dev Extend these patterns to your own protocol.
contract SampleVaultFuzzTest is Test {
    SampleVault vault;
    MockERC20 token;
    address alice = makeAddr("alice");

    function setUp() public {
        token = new MockERC20("Test Token", "TT", 18);
        vault = new SampleVault(address(token));
        token.mint(alice, type(uint128).max);
        vm.prank(alice);
        token.approve(address(vault), type(uint256).max);
    }

    /// @notice Depositing and immediately withdrawing should return the same amount (minus rounding).
    function testFuzz_depositWithdrawRoundTrip(uint256 amount) public {
        amount = bound(amount, 1, type(uint128).max);

        vm.startPrank(alice);
        uint256 sharesMinted = vault.deposit(amount, alice);
        uint256 assetsBack = vault.withdraw(sharesMinted, alice);
        vm.stopPrank();

        // Assets back should be <= deposited (rounding favors vault)
        assertLe(assetsBack, amount, "Fuzz: got more than deposited");
        // But should not lose more than 1 wei per operation
        assertGe(assetsBack, amount - 1, "Fuzz: lost more than 1 wei rounding");
    }

    /// @notice Preview functions should match actual execution.
    function testFuzz_previewMatchesActual(uint256 amount) public {
        amount = bound(amount, 1, type(uint128).max);

        uint256 previewShares = vault.previewDeposit(amount);

        vm.prank(alice);
        uint256 actualShares = vault.deposit(amount, alice);

        assertEq(previewShares, actualShares, "Fuzz: preview != actual deposit");
    }

    /// @notice Share price should never decrease from a deposit.
    function testFuzz_depositNeverDecreaseSharePrice(uint256 amount1, uint256 amount2) public {
        amount1 = bound(amount1, 1e18, type(uint64).max);
        amount2 = bound(amount2, 1e18, type(uint64).max);

        vm.prank(alice);
        vault.deposit(amount1, alice);

        uint256 priceBefore = (token.balanceOf(address(vault)) * 1e18) / vault.totalShares();

        vm.prank(alice);
        vault.deposit(amount2, alice);

        uint256 priceAfter = (token.balanceOf(address(vault)) * 1e18) / vault.totalShares();

        assertGe(priceAfter, priceBefore - 1, "Fuzz: share price decreased after deposit");
    }
}
