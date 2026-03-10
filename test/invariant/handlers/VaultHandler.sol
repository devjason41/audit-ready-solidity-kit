// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SampleVault} from "../../../src/SampleVault.sol";
import {MockERC20} from "../../mocks/MockERC20.sol";

/// @title VaultHandler
/// @notice Handler contract for invariant testing. Foundry calls these functions
///         with random inputs during invariant runs.
/// @dev Ghost variables track expected state for cross-checking against the vault.
contract VaultHandler is Test {
    SampleVault public vault;
    MockERC20 public token;

    // Ghost variables for invariant tracking
    uint256 public ghost_sumOfShares;
    uint256 public ghost_totalDeposited;
    uint256 public ghost_totalWithdrawn;

    // Track all actors that have interacted with the vault
    address[] internal _actors;
    mapping(address => bool) internal _isActor;

    // Bounded actor pool
    uint256 constant NUM_ACTORS = 10;
    uint256 constant INITIAL_BALANCE = 10_000_000e18;

    constructor(SampleVault _vault, MockERC20 _token) {
        vault = _vault;
        token = _token;

        // Pre-fund actors
        for (uint256 i = 0; i < NUM_ACTORS; i++) {
            address actor = address(uint160(0x1000 + i));
            token.mint(actor, INITIAL_BALANCE);
            vm.prank(actor);
            token.approve(address(vault), type(uint256).max);
            _addActor(actor);
        }
    }

    /// @notice Handler: deposit random amount for a random actor.
    function deposit(uint256 actorSeed, uint256 amount) external {
        address actor = _selectActor(actorSeed);
        amount = bound(amount, 1, token.balanceOf(actor));

        vm.prank(actor);
        uint256 sharesMinted = vault.deposit(amount, actor);

        ghost_sumOfShares += sharesMinted;
        ghost_totalDeposited += amount;
    }

    /// @notice Handler: withdraw random shares for a random actor.
    function withdraw(uint256 actorSeed, uint256 sharesToBurn) external {
        address actor = _selectActor(actorSeed);
        uint256 actorShares = vault.shares(actor);
        if (actorShares == 0) return; // skip if no shares

        sharesToBurn = bound(sharesToBurn, 1, actorShares);

        vm.prank(actor);
        uint256 assetsOut = vault.withdraw(sharesToBurn, actor);

        ghost_sumOfShares -= sharesToBurn;
        ghost_totalWithdrawn += assetsOut;
    }

    function _selectActor(uint256 seed) internal view returns (address) {
        return _actors[seed % _actors.length];
    }

    function _addActor(address actor) internal {
        if (!_isActor[actor]) {
            _actors.push(actor);
            _isActor[actor] = true;
        }
    }

    function getActors() external view returns (address[] memory) {
        return _actors;
    }
}
