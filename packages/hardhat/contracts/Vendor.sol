pragma solidity ^0.8.20; //Do not change the solidity version as it negatively impacts submission grading
// SPDX-License-Identifier: MIT

import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

contract Vendor is Ownable {
    // event BuyTokens(address buyer, uint256 amountOfETH, uint256 amountOfTokens);

    // The ERC20 token this vendor is selling
    IERC20 public yourToken;

    // Price: how many tokens you get per 1 ETH
    uint256 public constant tokensPerEth = 100;

    // Emitted every time someone buys tokens
    event BuyTokens(address buyer, uint256 amountOfETH, uint256 amountOfTokens);

    // Emitted every time someone sells tokens
    event SellTokens(address seller, uint256 amountOfTokens, uint256 amountOfETH);

    // Constructor gets the token contract address and
    // sets the deployer as the initial owner
    constructor(address tokenAddress) Ownable(msg.sender) {
        yourToken = IERC20(tokenAddress);
    }

    // ========= BUY =========

    // ToDo: create a payable buyTokens() function:
    // Buy tokens by sending ETH to this function
    function buyTokens() external payable {
        // You must send some ETH
        require(msg.value > 0, "Send ETH to buy tokens");

        // How many tokens do we owe the buyer?
        // Example: msg.value = 0.1 ETH, tokensPerEth = 100
        // amountToBuy = 0.1 * 100 = 10 tokens (scaled by ERC20 decimals)
        uint256 amountToBuy = msg.value * tokensPerEth;

        // Check the vendor has enough tokens to sell
        uint256 vendorBalance = yourToken.balanceOf(address(this));
        require(vendorBalance >= amountToBuy, "Vendor has insufficient tokens");

        // Transfer tokens to the buyer
        bool sent = yourToken.transfer(msg.sender, amountToBuy);
        require(sent, "Token transfer failed");

        // Emit the BuyTokens event
        emit BuyTokens(msg.sender, msg.value, amountToBuy);
    }

    // ========= WITHDRAW =========

    // ToDo: create a withdraw() function that lets the owner withdraw ETH
    // Owner can withdraw all ETH from this contract
    function withdraw() external onlyOwner {
        uint256 contractBalance = address(this).balance;
        require(contractBalance > 0, "Nothing to withdraw");

        // Send all ETH to the owner
        (bool success, ) = owner().call{value: contractBalance}("");
        require(success, "Withdraw failed");
    }

    // ========= SELL =========
    // ToDo: create a sellTokens(uint256 _amount) function:
    // User sells `_amount` tokens back to the Vendor and receives ETH
    function sellTokens(uint256 _amount) external {
        require(_amount > 0, "Specify an amount of token to sell");

        // 1. Check the user actually has `_amount` tokens
        uint256 userBalance = yourToken.balanceOf(msg.sender);
        require(userBalance >= _amount, "Your balance is lower than the amount of tokens you want to sell");

        // 2. Calculate how much ETH to send back
        //    If tokensPerEth = 100, selling 100 tokens -> 1 ETH (in wei)
        uint256 amountOfETHToTransfer = _amount / tokensPerEth;
        require(amountOfETHToTransfer > 0, "Amount is too small to convert to ETH");

        // 3. Check the Vendor has enough ETH
        uint256 vendorEthBalance = address(this).balance;
        require(vendorEthBalance >= amountOfETHToTransfer, "Vendor has insufficient ETH");

        // 4. Pull tokens from the user to the Vendor using transferFrom
        //    (requires user to have approved Vendor beforehand)
        bool sent = yourToken.transferFrom(msg.sender, address(this), _amount);
        require(sent, "Token transfer failed");

        // 5. Send ETH to the user
        (bool success, ) = msg.sender.call{value: amountOfETHToTransfer}("");
        require(success, "Failed to send ETH");

        emit SellTokens(msg.sender, _amount, amountOfETHToTransfer);
    }

}
