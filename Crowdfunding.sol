
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

contract Crowdfunding {

    struct Campaign {
        uint id;
        address owner;
        string title;
        string description;
        uint target;
        uint deadline;
    }

    uint public campaignCount;

    mapping(uint => Campaign) public campaigns;

    mapping(uint => uint) public totalCollected;

    mapping(uint => uint) public contributorCount;

    mapping(uint => mapping(address => uint)) public contributions;

    mapping(uint => bool) public successful;

    mapping(uint => bool) public fundsWithdrawn;

    mapping(uint => uint) public totalRefunded;

    mapping(uint => uint) public totalWithdrawn;

    // Reentrancy protection
    bool private locked;

    modifier nonReentrant() {
        require(!locked, "Reentrancy detected");

        locked = true;

        _;

        locked = false;
    }

    // Create Campaign
    function createCampaign(
        string memory title,
        string memory description,
        uint target,
        uint deadline
    ) public {

        require(bytes(title).length > 0, "Title required");
        require(target > 0, "Target must be greater than zero");
        require(deadline > block.timestamp, "Invalid deadline");

        campaignCount++;

        campaigns[campaignCount] = Campaign(
            campaignCount,
            msg.sender,
            title,
            description,
            target,
            deadline
        );
    }

    // View Campaign
    function getCampaign(uint id)
        public
        view
        returns (Campaign memory)
    {
        require(id > 0 && id <= campaignCount, "Invalid campaign");

        return campaigns[id];
    }

    // Contribution Function
    function contribute(uint id) public payable {

        require(id > 0 && id <= campaignCount, "Invalid campaign");

        require(block.timestamp < campaigns[id].deadline, "Campaign ended");

        require(!successful[id], "Target already reached");

        require(msg.value > 0, "Send some ETH");

        if (contributions[id][msg.sender] == 0) {
            contributorCount[id]++;
        }

        contributions[id][msg.sender] += msg.value;

        totalCollected[id] += msg.value;

        if (totalCollected[id] >= campaigns[id].target) {
            successful[id] = true;
        }
    }

    // Withdraw Funds
    function withdraw(uint id) public nonReentrant {

    require(id > 0 && id <= campaignCount, "Invalid campaign");

    require(msg.sender == campaigns[id].owner, "Only owner can withdraw");

    require(successful[id], "Target not reached");

    require(!fundsWithdrawn[id], "Already withdrawn");

    uint amount = totalCollected[id];

    require(amount > 0, "No funds available");

    fundsWithdrawn[id] = true;

    totalWithdrawn[id] += amount;

    (bool success, ) = payable(msg.sender).call{value: amount}("");

    require(success, "Transfer failed");
}
    // Claim Refund
    function claimRefund(uint id) public nonReentrant {

    require(id > 0 && id <= campaignCount, "Invalid campaign");

    require(block.timestamp >= campaigns[id].deadline, "Deadline not over");

    require(!successful[id], "Campaign successful");

    uint amount = contributions[id][msg.sender];

    require(amount > 0, "No refund available");

    require(
        totalRefunded[id] + amount <= totalCollected[id],
        "Refund exceeds collected funds"
    );

    contributions[id][msg.sender] = 0;

    totalRefunded[id] += amount;

    (bool success, ) = payable(msg.sender).call{value: amount}("");

    require(success, "Refund failed");
}
}
