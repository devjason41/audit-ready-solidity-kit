// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SampleVault} from "../src/SampleVault.sol";
import {MockERC20} from "./mocks/MockERC20.sol";

contract SampleVaultTest is Test {
    SampleVault vault;
    MockERC20 token;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        token = new MockERC20("Test Token", "TT", 18);
        vault = new SampleVault(address(token));

        token.mint(alice, 1_000_000e18);
        token.mint(bob, 1_000_000e18);

        vm.prank(alice);
        token.approve(address(vault), type(uint256).max);

        vm.prank(bob);
        token.approve(address(vault), type(uint256).max);
    }

    function test_deposit() public {
        vm.prank(alice);
        uint256 shares = vault.deposit(100e18, alice);

        assertEq(shares, 100e18, "First deposit should be 1:1");
        assertEq(vault.shares(alice), 100e18);
        assertEq(vault.totalShares(), 100e18);
        assertEq(vault.totalAssets(), 100e18);
    }

    function test_withdraw() public {
        vm.prank(alice);
        vault.deposit(100e18, alice);

        vm.prank(alice);
        uint256 assets = vault.withdraw(50e18, alice);

        assertEq(assets, 50e18);
        assertEq(vault.shares(alice), 50e18);
        assertEq(token.balanceOf(alice), 999_950e18);
    }

    function test_revert_deposit_zero() public {
        vm.prank(alice);
        vm.expectRevert(SampleVault.ZeroAmount.selector);
        vault.deposit(0, alice);
    }

    function test_revert_withdraw_insufficient() public {
        vm.prank(alice);
        vault.deposit(100e18, alice);

        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(SampleVault.InsufficientShares.selector, 200e18, 100e18));
        vault.withdraw(200e18, alice);
    }

    function test_multiuser_share_accounting() public {
        // Alice deposits 100
        vm.prank(alice);
        vault.deposit(100e18, alice);

        // Simulate yield: send 100 extra tokens to vault
        token.mint(address(vault), 100e18);

        // Bob deposits 100 — should get fewer shares since vault is richer
        vm.prank(bob);
        uint256 bobShares = vault.deposit(100e18, bob);

        // Bob should get 50 shares (100 * 100 / 200 = 50)
        assertEq(bobShares, 50e18, "Bob should get proportional shares");

        // Alice withdraws all — should get 200 (her 100 + proportion of yield)
        vm.prank(alice);
        uint256 aliceAssets = vault.withdraw(100e18, alice);

        assertEq(aliceAssets, 200e18, "Alice should get her share of total assets");
    }
}
