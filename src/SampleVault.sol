// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "lib/openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

/// @title SampleVault
/// @notice Minimal ERC4626-style vault demonstrating audit-ready patterns.
/// @dev This is a demonstration contract. Do not use in production without a full audit.
contract SampleVault is ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable asset;
    uint256 public totalShares;
    mapping(address => uint256) public shares;

    event Deposit(address indexed caller, address indexed owner, uint256 assets, uint256 sharesMinted);
    event Withdraw(address indexed caller, address indexed owner, uint256 assets, uint256 sharesBurned);

    error ZeroAmount();
    error ZeroShares();
    error InsufficientShares(uint256 requested, uint256 available);

    constructor(address _asset) {
        require(_asset != address(0), "zero address");
        asset = IERC20(_asset);
    }

    /// @notice Deposit assets and receive shares proportional to vault holdings.
    /// @param assets Amount of underlying tokens to deposit.
    /// @param receiver Address that will receive the minted shares.
    /// @return sharesMinted Number of shares minted.
    function deposit(uint256 assets, address receiver) external nonReentrant returns (uint256 sharesMinted) {
        if (assets == 0) revert ZeroAmount();

        sharesMinted = _convertToShares(assets);
        if (sharesMinted == 0) revert ZeroShares();

        asset.safeTransferFrom(msg.sender, address(this), assets);

        totalShares += sharesMinted;
        shares[receiver] += sharesMinted;

        emit Deposit(msg.sender, receiver, assets, sharesMinted);
    }

    /// @notice Withdraw assets by burning shares.
    /// @param sharesToBurn Number of shares to burn.
    /// @param receiver Address that will receive the underlying assets.
    /// @return assetsOut Amount of underlying tokens returned.
    function withdraw(uint256 sharesToBurn, address receiver) external nonReentrant returns (uint256 assetsOut) {
        if (sharesToBurn == 0) revert ZeroAmount();
        if (shares[msg.sender] < sharesToBurn) {
            revert InsufficientShares(sharesToBurn, shares[msg.sender]);
        }

        assetsOut = _convertToAssets(sharesToBurn);

        shares[msg.sender] -= sharesToBurn;
        totalShares -= sharesToBurn;

        asset.safeTransfer(receiver, assetsOut);

        emit Withdraw(msg.sender, receiver, assetsOut, sharesToBurn);
    }

    /// @notice Convert an asset amount to shares using current exchange rate.
    function _convertToShares(uint256 assets) internal view returns (uint256) {
        uint256 supply = totalShares;
        uint256 totalAssets = asset.balanceOf(address(this));
        if (supply == 0 || totalAssets == 0) {
            return assets; // 1:1 on first deposit
        }
        return (assets * supply) / totalAssets;
    }

    /// @notice Convert a share amount to assets using current exchange rate.
    function _convertToAssets(uint256 _shares) internal view returns (uint256) {
        uint256 supply = totalShares;
        if (supply == 0) return 0;
        return (_shares * asset.balanceOf(address(this))) / supply;
    }

    /// @notice View function: preview deposit output.
    function previewDeposit(uint256 assets) external view returns (uint256) {
        return _convertToShares(assets);
    }

    /// @notice View function: preview withdraw output.
    function previewWithdraw(uint256 _shares) external view returns (uint256) {
        return _convertToAssets(_shares);
    }

    /// @notice Total assets held by the vault.
    function totalAssets() external view returns (uint256) {
        return asset.balanceOf(address(this));
    }
}
