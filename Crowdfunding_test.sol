
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import "remix_tests.sol";
import "../Crowdfunding.sol";

contract OtherUser {
    function tryWithdraw(Crowdfunding c, uint id)
        public
        returns (bool)
    {
        (bool success, ) = address(c).call(
            abi.encodeWithSignature("withdraw(uint256)", id)
        );

        return success;
    }
}

contract CrowdfundingTest {

    Crowdfunding crowdfunding;

    // Accept ETH from withdrawals
    receive() external payable {}

    // Create a fresh campaign before every test
    function beforeEach() public {
        crowdfunding = new Crowdfunding();

        crowdfunding.createCampaign(
            "Education",
            "Help students",
            1 ether,
            block.timestamp + 1 days
        );
    }

    // Test 1: Campaign creation
    function testCreateCampaign() public {
        Assert.equal(
            crowdfunding.campaignCount(),
            uint(1),
            "Campaign not created"
        );
    }

    // Test 2: ETH contribution
    /// #value: 1000000000000000000
    function testContribution() public payable {
        crowdfunding.contribute{value: msg.value}(1);

        Assert.equal(
            crowdfunding.contributions(1, address(this)),
            1 ether,
            "Contribution failed"
        );
    }

    // Test 3: Total collected
    /// #value: 1000000000000000000
    function testTotalCollected() public payable {
        crowdfunding.contribute{value: msg.value}(1);

        Assert.equal(
            crowdfunding.totalCollected(1),
            1 ether,
            "Total amount incorrect"
        );
    }

    // Test 4: Contributor count
    /// #value: 1000000000000000000
    function testContributorCount() public payable {
        crowdfunding.contribute{value: msg.value}(1);

        Assert.equal(
            crowdfunding.contributorCount(1),
            uint(1),
            "Contributor count incorrect"
        );
    }

    // Test 5: Target reached
    /// #value: 1000000000000000000
    function testTargetReached() public payable {
        crowdfunding.contribute{value: msg.value}(1);

        Assert.ok(
            crowdfunding.successful(1),
            "Target not reached"
        );
    }

    // Test 6: Owner withdrawal
    /// #value: 1000000000000000000
    function testOwnerWithdrawal() public payable {
        crowdfunding.contribute{value: msg.value}(1);

        crowdfunding.withdraw(1);

        Assert.ok(
            crowdfunding.fundsWithdrawn(1),
            "Withdrawal failed"
        );
    }

    // Test 7: Unauthorized withdrawal
    function testUnauthorizedWithdrawal() public {
        OtherUser other = new OtherUser();

        bool result = other.tryWithdraw(crowdfunding, 1);

        Assert.equal(
            result,
            false,
            "Unauthorized withdrawal allowed"
        );
    }

    // Test 8: Duplicate withdrawal
    /// #value: 1000000000000000000
    function testDuplicateWithdrawal() public payable {
        crowdfunding.contribute{value: msg.value}(1);

        crowdfunding.withdraw(1);

        (bool result, ) = address(crowdfunding).call(
            abi.encodeWithSignature("withdraw(uint256)", 1)
        );

        Assert.equal(
            result,
            false,
            "Second withdrawal allowed"
        );
    }

    // Test 9: Refund before deadline
    function testRefundBeforeDeadline() public {
        (bool result, ) = address(crowdfunding).call(
            abi.encodeWithSignature("claimRefund(uint256)", 1)
        );

        Assert.equal(
            result,
            false,
            "Refund allowed before deadline"
        );
    }
}
