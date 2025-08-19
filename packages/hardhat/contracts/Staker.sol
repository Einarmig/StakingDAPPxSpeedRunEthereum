// SPDX-License-Identifier: MIT
pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading

import "hardhat/console.sol";
import "./ExampleExternalContract.sol";

/**
 * @title Staker
 * @dev A contract that allows users to stake Ether and execute a completion call if threshold is met
 * @notice This contract manages staking with a deadline and threshold mechanism
 */
contract Staker {
    /// @notice Mapping to track each user's staked balance
    /// @dev Maps user address to their total staked amount
    mapping(address => uint256) public balances;
    
    /// @notice The minimum threshold required to complete the staking process
    /// @dev Set to 1 ether as the target amount
    uint256 public constant threshold = 1 ether;
    
    /// @notice The deadline timestamp for the staking period
    /// @dev Set to 72 hours from contract deployment
    uint256 public deadline = block.timestamp + 72 hours;
    
    /// @notice Flag indicating if withdrawals are allowed
    /// @dev Set to true only if staking fails to meet threshold after deadline
    bool public openForWithdraw = false;
    
    /// @notice Reference to the external contract that will be completed
    /// @dev Instance of ExampleExternalContract
    ExampleExternalContract public exampleExternalContract;

    /**
     * @notice Emitted when a user stakes Ether
     * @param staker The address of the staker
     * @param deposit The amount of Ether staked
     */
    event Stake(address indexed staker, uint256 deposit);

    /**
     * @notice Constructor to initialize the Staker contract
     * @dev Sets the address of the external contract to be completed
     * @param exampleExternalContractAddress Address of the ExampleExternalContract
     */
    constructor(address exampleExternalContractAddress) {
        exampleExternalContract = ExampleExternalContract(exampleExternalContractAddress);
    }

    /**
     * @notice Modifier to ensure the external contract is not already completed
     * @dev Reverts if the external contract's completed flag is true
     */
    modifier notCompleted() {
        require(exampleExternalContract.completed() == false, "NotCompleted");
        _;
    }

    /**
     * @notice Allows users to stake Ether
     * @dev Updates the user's balance and emits a Stake event
     * @dev Can only be called while the external contract is not completed
     * @dev Reverts if sender is the zero address
     */
    function stake() public payable notCompleted {
        require(msg.sender != address(0), 'InvalidAddress');
        balances[msg.sender] += msg.value;
        emit Stake(msg.sender, msg.value);
    }

    /**
     * @notice Executes the completion process after deadline
     * @dev If threshold is met, completes the external contract with all funds
     * @dev If threshold is not met, opens withdrawals for users
     * @dev Can only be called after deadline and while external contract is not completed
     */
    function execute() public notCompleted {
        require(timeLeft() == 0, 'notFinishStake');
        if (address(this).balance >= threshold) {
            exampleExternalContract.complete{value: address(this).balance}();
        } else {
            openForWithdraw = true;
        }
    }

    /**
     * @notice Allows users to withdraw their staked funds
     * @dev Can only be called when withdrawals are open and external contract is not completed
     * @dev Transfers the user's entire staked balance back to them
     */
    function withdraw() public notCompleted {
        require(openForWithdraw == true, 'AwaitMoreForWithdraw');
        payable(msg.sender).transfer(balances[msg.sender]);
    }

    /**
     * @notice Returns the time remaining until the deadline
     * @dev Returns 0 if deadline has passed, otherwise returns seconds remaining
     * @return time The number of seconds left until deadline (0 if deadline passed)
     */
    function timeLeft() public view returns(uint256 time) {
        if (deadline <= block.timestamp) {
            time = 0;
        } else {
            time = deadline - block.timestamp;
        }
        return time;
    }

    /**
     * @notice Receive function that automatically calls stake()
     * @dev Allows direct Ether transfers to the contract to be treated as stakes
     * @dev Called when Ether is sent to the contract without any function call data
     */
    receive() external payable {
        stake();
    }
}