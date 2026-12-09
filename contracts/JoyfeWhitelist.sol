// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts@5.0.2/access/Ownable.sol";

/// @title joyfewhitelist
/// @notice aquí guardamos quién puede jugar y quién sigue baneado
contract JoyfeWhitelist is Ownable {
    /// @dev el primer estado vale cero, asi que una dirección nueva queda sin registrar sin tener que guardarla
    enum Status {
        Unregistered,
        Allowed,
        Banned
    }

    /// @notice mientras esté en cero, solo el propietario puede cambiar los permisos
    address public game;

    mapping(address => Status) private _playerStatuses;

    /// @notice deja apuntado qué juego podía cambiar permisos antes y cuál puede ahora
    /// @param previousGame dirección que tenía el permiso
    /// @param newGame dirección que se queda con el permiso
    event GameUpdated(address indexed previousGame, address indexed newGame);

    /// @notice queda apuntado que esta dirección ya puede jugar
    /// @param player dirección a la que se dio permiso
    event PlayerAllowed(address indexed player);

    /// @notice queda apuntado que esta dirección ya no puede jugar
    /// @param player dirección que se ha baneado
    event PlayerBanned(address indexed player);

    /// @notice queda apuntado que se quitó el baneo, aún falta volver a dar permiso
    /// @param player dirección que se ha desbaneado
    event PlayerUnbanned(address indexed player);

    /// @notice reservamos la dirección cero para cuando todavía no hay juego configurado
    error InvalidGameAddress();

    /// @notice la dirección cero no corresponde a ningún jugador
    error InvalidPlayerAddress();

    /// @notice quien llamó no es el propietario ni el juego autorizado
    /// @param caller dirección que intentó cambiar un permiso
    error UnauthorizedCaller(address caller);

    /// @notice hay que quitar el baneo antes de volver a dar permiso
    /// @param player dirección que sigue baneada
    error PlayerIsBanned(address player);

    /// @notice solo podemos quitar un baneo que siga activo
    /// @param player dirección que se intentó desbanear
    error PlayerNotBanned(address player);

    /// @dev sirve para que el juego pueda cambiar permisos sin tener que ser el propietario
    modifier onlyOwnerOrGame() {
        address caller = msg.sender;
        if (caller == address(0) || (caller != owner() && caller != game)) {
            revert UnauthorizedCaller(caller);
        }
        _;
    }

    /// @notice quien lo despliega se queda a cargo de configurar el juego y gestionar los permisos
    constructor() Ownable(msg.sender) {}

    /// @notice conecta la lista con el juego que va a usar los permisos
    /// @param newGame dirección del juego que podrá cambiar los permisos
    function setGame(address newGame) external onlyOwner {
        if (newGame == address(0)) {
            revert InvalidGameAddress();
        }

        address previousGame = game;
        game = newGame;
        emit GameUpdated(previousGame, newGame);
    }

    /// @notice da permiso para jugar, pero si hay un baneo el propietario tiene que quitarlo primero
    /// @param player dirección a la que se quiere dar permiso
    function allowPlayer(address player) external onlyOwnerOrGame {
        if (player == address(0)) {
            revert InvalidPlayerAddress();
        }
        if (_playerStatuses[player] == Status.Banned) {
            revert PlayerIsBanned(player);
        }

        _playerStatuses[player] = Status.Allowed;
        emit PlayerAllowed(player);
    }

    /// @notice bloquea a un jugador aunque todavía no se haya registrado
    /// @param player dirección que se quiere banear
    function banPlayer(address player) external onlyOwnerOrGame {
        if (player == address(0)) {
            revert InvalidPlayerAddress();
        }

        _playerStatuses[player] = Status.Banned;
        emit PlayerBanned(player);
    }

    /// @notice quita el baneo y deja al jugador sin permiso hasta que se lo vuelvan a dar
    /// @param player dirección que se quiere desbanear
    function unbanPlayer(address player) external onlyOwner {
        if (player == address(0)) {
            revert InvalidPlayerAddress();
        }
        if (_playerStatuses[player] != Status.Banned) {
            revert PlayerNotBanned(player);
        }

        _playerStatuses[player] = Status.Unregistered;
        emit PlayerUnbanned(player);
    }

    /// @notice sirve para saber si esta dirección tiene permiso para jugar
    /// @param player dirección que se quiere consultar
    /// @return true si esta dirección tiene permiso
    function isAllowed(address player) external view returns (bool) {
        return _playerStatuses[player] == Status.Allowed;
    }

    /// @notice sirve para distinguir un baneo de una dirección que todavía no tiene permiso
    /// @param player dirección que se quiere consultar
    /// @return true si el baneo sigue activo
    function isBanned(address player) external view returns (bool) {
        return _playerStatuses[player] == Status.Banned;
    }
}
