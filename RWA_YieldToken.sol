// SPDX-License-Identifier: MIT
/* Project: BNB Real World Bond (brBOND)
   Standard: ERC-4626 (Tokenized Vaults for RWA)
*/
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";

contract RWA_YieldToken is ERC4626, Ownable, Pausable {
    
    uint256 public annualYieldRate = 500; // 500 = 5%
    uint256 public constant PERCENT_BASE = 10000;

    mapping(address => bool) public isBlacklisted;
    mapping(address => bool) public isWhitelisted;

    event YieldDistributed(uint256 totalAmount);
    event BlacklistUpdated(address user, bool status);
    event WhitelistUpdated(address user, bool status);

    constructor(IERC20 _asset) 
        ERC4626(_asset) 
        ERC20("BNB Real World Bond", "brBOND") 
        Ownable(msg.sender) 
    {}

    // --- Compliance ---
    
    function updateWhitelist(address _user, bool _status) external onlyOwner {
        isWhitelisted[_user] = _status;
        emit WhitelistUpdated(_user, _status);
    }

    function toggleBlacklist(address _user, bool _status) external onlyOwner {
        isBlacklisted[_user] = _status;
        emit BlacklistUpdated(_user, _status);
    }

    // --- The Yield Engine ---

    function injectYield(uint256 _amount) external onlyOwner whenNotPaused {
        require(_amount > 0, "Amount must be greater than 0");
        require(IERC20(asset()).transferFrom(msg.sender, address(this), _amount), "Transfer Failed");
        emit YieldDistributed(_amount);
    }

    // --- Hooks ---

    function _update(address from, address to, uint256 value) internal override whenNotPaused {
        require(!isBlacklisted[from] && !isBlacklisted[to], "Security: Blacklisted");
        
        if (from == address(0)) {
            // Deposit/Mint
            require(isWhitelisted[to], "Compliance: Receiver must be KYC verified");
        } else if (to != address(0)) {
            // Transfer
            require(isWhitelisted[from] && isWhitelisted[to], "Compliance: Both users must be KYC verified");
        }

        super._update(from, to, value);
    }

    // --- Control Functions ---
    function pause() external onlyOwner { _pause(); }
    function unpause() external onlyOwner { _unpause(); }
}
