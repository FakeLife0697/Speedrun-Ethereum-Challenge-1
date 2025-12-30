// SPDX-License-Identifier: MIT
pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading

import "hardhat/console.sol";
import "./ExampleExternalContract.sol";

contract Staker {
    ExampleExternalContract public exampleExternalContract;

    constructor(address exampleExternalContractAddress) {
        exampleExternalContract = ExampleExternalContract(exampleExternalContractAddress);
        deadline = block.timestamp + 72 hours;
    }

    // Collect funds in a payable `stake()` function and track individual `balances` with a mapping:
    // (Make sure to add a `Stake(address,uint256)` event and emit it for the frontend `All Stakings` tab to display)

    mapping(address => uint256) public balances;

    event Stake(address indexed sender, uint256 amount);

    uint256 public constant threshold = 1 ether;
    uint256 public immutable deadline;

    bool public openForWithdraw;
    bool public executed;

    function stake() public payable {
        require(block.timestamp < deadline, "Staking period is over");
        require(msg.value > 0, "No value sent");

        balances[msg.sender] += msg.value;
        emit Stake(msg.sender, msg.value);
    }

    // After some `deadline` allow anyone to call an `execute()` function
    // If the deadline has passed and the threshold is met, it should call `exampleExternalContract.complete{value: address(this).balance}()`

    function execute() public {
        require(timeLeft() == 0, "Deadline not reached");
        require(!executed, "Already executed");
        executed = true;

        if (address(this).balance >= threshold) {
            exampleExternalContract.complete{ value: address(this).balance }();
        } else {
            openForWithdraw = true;
        }
    }

    // If the `threshold` was not met, allow everyone to call a `withdraw()` function to withdraw their balance

    function withdraw() public {
        require(timeLeft() == 0, "Deadline not reached");
        require(openForWithdraw || address(this).balance < threshold, "Withdrawals not enabled");
        require(!exampleExternalContract.completed(), "Staking completed");

        uint256 amount = balances[msg.sender];
        require(amount > 0, "Nothing to withdraw");

        balances[msg.sender] = 0;
        (bool success, ) = msg.sender.call{ value: amount }("");
        require(success, "Transfer failed");
    }

    // Add a `timeLeft()` view function that returns the time left before the deadline for the frontend

    function timeLeft() public view returns (uint256) {
        if (block.timestamp >= deadline) return 0;
        return deadline - block.timestamp;
    }

    // Add the `receive()` special function that receives eth and calls stake()

    receive() external payable {
        stake();
    }
}
