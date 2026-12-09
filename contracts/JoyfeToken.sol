// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts@5.0.2/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts@5.0.2/access/Ownable.sol";

/// @title joyfetoken
/// @notice la moneda del juego empieza en cero y el juego es quien pone mas en circulación
contract JoyfeToken is ERC20, Ownable {
    /// @notice empieza en la dirección cero para que nadie pueda crear tokens antes de conectar el juego
    address public game;

    /// @notice deja apuntado qué dirección podía crear tokens antes y cuál puede ahora
    /// @param previousGame dirección que tenía el permiso
    /// @param newGame dirección que se queda con el permiso
    event GameUpdated(address indexed previousGame, address indexed newGame);

    /// @notice reservamos la dirección cero para cuando todavía no hay juego configurado
    error InvalidGameAddress();

    /// @notice quien llamó no es el juego autorizado
    /// @param caller dirección que intentó crear tokens
    error UnauthorizedGameCaller(address caller);

    /// @dev miramos la dirección guardada en cada llamada, asi el juego anterior pierde el permiso al cambiarla
    modifier onlyGame() {
        if (game == address(0) || msg.sender != game) {
            revert UnauthorizedGameCaller(msg.sender);
        }
        _;
    }

    /// @notice arranca sin crear tokens y le deja la configuración a quien lo despliega
    constructor() ERC20("JoyfeToken", "JOY") Ownable(msg.sender) {}

    /// @notice sirve para conectar el juego después de desplegar el token o para cambiarlo más adelante
    /// @param newGame dirección del juego que va a poder crear tokens
    function setGame(address newGame) external onlyOwner {
        if (newGame == address(0)) {
            revert InvalidGameAddress();
        }

        address previousGame = game;
        game = newGame;
        emit GameUpdated(previousGame, newGame);
    }

    /// @notice el juego usa esto para entregar los joy de un cambio o de una recompensa
    /// @param to dirección que recibe los tokens
    /// @param amount cantidad en unidades mínimas, un joy son 10^18 unidades
    function mint(address to, uint256 amount) external onlyGame {
        _mint(to, amount);
    }
}
