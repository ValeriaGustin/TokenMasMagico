// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract Ambulancia1Token is ERC20, ERC20Pausable, Ownable {
    address public treasury;
    uint8 public tax; // porcentaje del impuesto
    mapping(address => bool) private isFeeExempt;

    event TreasuryChanged(address indexed oldTreasury, address indexed newTreasury);
    event TaxChanged(uint8 oldTax, uint8 newTax);
    event FeeExemptionSet(address indexed account, bool isExempt);
    
    constructor(
        address _recipient,
        address _initialOwner,
        address _treasury,
        uint8 _tax
    )
        ERC20("Ambulancia-1Token", "AMB")
        Ownable(_initialOwner)
    {
        require(_treasury != address(0), "Invalid treasury address");
        require(_tax <= 100, "Tax must be <= 100");

        treasury = _treasury;
        tax = _tax;

        // 1,000,000 tokens iniciales (con 18 decimales)
        _mint(_recipient, 1_000_000 * 10 ** decimals());
    }

    // --- Funciones del owner ---

    function setTax(uint8 _newTax) external onlyOwner {
        require(_newTax <= 100, "Tax must be <= 100");
        emit TaxChanged(tax, _newTax);
        tax = _newTax;
    }

    function setTreasury(address _newTreasury) external onlyOwner {
        require(_newTreasury != address(0), "Invalid treasury address");
        emit TreasuryChanged(treasury, _newTreasury);
        treasury = _newTreasury;
    }

    function setFeeExemption(address _account, bool _isExempt) external onlyOwner {
        isFeeExempt[_account] = _isExempt;
        emit FeeExemptionSet(_account, _isExempt);
    }

    function pause() external onlyOwner {
        _pause();
        emit Paused(msg.sender);
    }

    function unpause() external onlyOwner {
        _unpause();
        emit Unpaused(msg.sender);
    }

    // --- Lógica de transferencias con fee ---
    function _update(address from, address to, uint256 amount)
        internal
        override(ERC20, ERC20Pausable)
    {
        if (paused()) revert("Token transfers are paused");

        if (from != address(0) && to != address(0) && tax > 0) {
            if (!isFeeExempt[from]) {
                uint256 fee = (amount * tax) / 100;
                uint256 netAmount = amount - fee;

                super._update(from, treasury, fee);
                super._update(from, to, netAmount);
                return;
            }
        }
        super._update(from, to, amount);
    }
}