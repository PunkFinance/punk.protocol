// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;
pragma experimental ABIEncoderV2;

import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "./interfaces/ForgeInterface.sol";
import "./ForgeStorage.sol";
import "./Saver.sol";

contract SolanaForge is ForgeInterface, ForgeStorage, Initializable {
    using SafeMath for uint256;

    event Initialize();
    
    address creator;
    
    modifier onlyCreator() {
        require(creator == msg.sender, "FORGE : Not Creator");
        _;
    }

    constructor() {
        creator = msg.sender;
    }

    function initialize(address model_, address token_) public initializer onlyCreator {
        _model = model_;
        _token = token_;
        emit Initialize();
    }

    function modelAddress() external view override returns (address) {
        return _model;
    }

    function withdrawable(address account, uint index) external view override returns(uint) {
        require(index < _savers[account].length, "FORGE: Invalid index");
        Saver memory sv = _savers[account][index];
        if (sv.status != 1 || block.timestamp < sv.startTimestamp) return 0;
        
        uint256 elapsed = block.timestamp.sub(sv.updatedTimestamp);
        uint256 periods = elapsed.div(sv.interval);
        if (periods == 0) return 0;
        
        uint256 amountPerPeriod = sv.mint.div(sv.count);
        uint256 maxWithdrawable = amountPerPeriod.mul(periods);
        uint256 alreadyReleased = sv.released;
        
        return maxWithdrawable > alreadyReleased ? maxWithdrawable.sub(alreadyReleased) : 0;
    }

    function countByAccount(address account) external view override returns (uint) {
        return _savers[account].length;
    }

    function craftingSaver(uint amount, uint startTimestamp, uint count, uint interval) external override returns(bool) {
        return _craftingSaver(amount, startTimestamp, count, interval, bytes12(0));
    }

    function craftingSaver(uint amount, uint startTimestamp, uint count, uint interval, bytes12 referral) external override returns(bool) {
        return _craftingSaver(amount, startTimestamp, count, interval, referral);
    }
    
    function _craftingSaver(uint amount, uint startTimestamp, uint count, uint interval, bytes12 referral) internal returns(bool) {
        require(amount > 0, "FORGE: Amount must be > 0");
        require(count > 0, "FORGE: Count must be > 0");
        require(interval > 0, "FORGE: Interval must be > 0");
        require(startTimestamp >= block.timestamp, "FORGE: Start in past");

        uint index = _savers[msg.sender].length;
        
        Saver memory sv;
        sv.createTimestamp = block.timestamp;
        sv.startTimestamp = startTimestamp;
        sv.count = count;
        sv.interval = interval;
        sv.mint = amount;
        sv.released = 0;
        sv.accAmount = 0;
        sv.relAmount = 0;
        sv.score = 0;
        sv.status = 1;
        sv.updatedTimestamp = startTimestamp;
        sv.ref = referral;
        
        _savers[msg.sender].push(sv);
        emit CraftingSaver(msg.sender, index, amount);
        return true;
    }

    function addDeposit(uint index, uint amount) external override returns(bool) {
        require(index < _savers[msg.sender].length, "FORGE: Invalid index");
        _savers[msg.sender][index].mint = _savers[msg.sender][index].mint.add(amount);
        emit AddDeposit(msg.sender, index, amount);
        return true;
    }

    function withdraw(uint index, uint amount) external override returns(bool) {
        require(index < _savers[msg.sender].length, "FORGE: Invalid index");
        Saver storage sv = _savers[msg.sender][index];
        require(sv.status == 1, "FORGE: Saver not active");
        
        sv.released = sv.released.add(amount);
        sv.updatedTimestamp = block.timestamp;
        
        Transaction memory txLog;
        txLog.pos = true;
        txLog.timestamp = block.timestamp;
        txLog.amount = amount;
        _transactions[msg.sender][index].push(txLog);
        
        emit Withdraw(msg.sender, index, amount);
        return true;
    }

    function terminateSaver(uint index) external override returns(bool) {
        require(index < _savers[msg.sender].length, "FORGE: Invalid index");
        Saver storage sv = _savers[msg.sender][index];
        require(sv.status == 1, "FORGE: Saver already terminated");
        
        sv.status = 0;
        emit Terminate(msg.sender, index, sv.mint.sub(sv.released));
        return true;
    }

    function countAll() external view override returns(uint) {
        return _count;
    }

    function saver(address account, uint index) external view override returns(Saver memory) {
        require(index < _savers[account].length, "FORGE: Invalid index");
        return _savers[account][index];
    }

    function transactions(address account, uint index) external view override returns(Transaction[] memory) {
        require(index < _savers[account].length, "FORGE: Invalid index");
        return _transactions[account][index];
    }

    function totalScore() external view override returns(uint256) {
        return _totalScore;
    }

    function getExchangeRate() external view override returns(uint) {
        return 1e18;
    }

    function getBonus() external view override returns(uint) {
        return 0;
    }

    function getTotalVolume() external view override returns(uint) {
        return 0;
    }
    
    function setModel(address from, address to) external override {
        emit SetModel(from, to);
    }
}
