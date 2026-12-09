// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts@5.0.2/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts@5.0.2/utils/ReentrancyGuard.sol";
import {JoyfeToken} from "./JoyfeToken.sol";
import {JoyfeWhitelist} from "./JoyfeWhitelist.sol";

/// @title joyfegame
/// @notice aquí los jugadores se apuntan, cambian eth por joy y compran ítems
contract JoyfeGame is Ownable, ReentrancyGuard {
    /// @dev usamos el alias vacío para reconocer a quien no se ha registrado
    struct Player {
        string nickname;
        uint256 registeredAt;
        uint256 itemsPurchased;
    }

    /// @dev dejamos libre el identificador cero para detectar ítems que no existen
    struct Item {
        uint256 id;
        string name;
        uint256 price;
        uint256 stock;
        bool active;
    }

    /// @notice cuántos joy recibe el jugador por cada eth
    uint256 public constant JOY_PER_ETH = 1_000;

    /// @notice usamos el mismo token para dar joy y para cobrar las compras
    JoyfeToken public immutable token;

    /// @notice consultamos esta lista para saber quién tiene permiso para jugar
    JoyfeWhitelist public immutable whitelist;

    /// @notice saldo en wei a partir del cual se manda todo al propietario
    uint256 public immutable withdrawalThreshold;

    mapping(address => Player) private _players;
    mapping(uint256 => Item) private _items;

    // guardamos una entrada por unidad, asi el inventario se puede devolver tal cual
    mapping(address => uint256[]) private _inventories;
    event PlayerRegistered(address indexed player, string nickname);
    event TokensSwapped(address indexed player, uint256 ethAmount, uint256 joyAmount);
    event ItemCreated(uint256 indexed itemId, string name, uint256 price, uint256 stock);
    event ItemActiveUpdated(uint256 indexed itemId, bool active);
    event ItemPurchased(address indexed player, uint256 indexed itemId, uint256 price);
    event EthWithdrawn(address indexed recipient, uint256 amount);
    event PlayerRewarded(address indexed player, uint256 amount);

    // todos las excepciones (podriamos poner mensajitos, pero para ahorrar gas y eso)
    error InvalidDependency(address dependency);
    error PlayerNotRegistered(address player);
    error PlayerNotAllowed(address player);
    error PlayerAlreadyRegistered(address player);
    error EmptyNickname();
    error ZeroEthAmount();
    error InvalidItemData();
    error ItemAlreadyExists(uint256 itemId);
    error ItemNotFound(uint256 itemId);
    error ItemInactive(uint256 itemId);
    error ItemOutOfStock(uint256 itemId);
    error TokenTransferFailed();
    error NoWithdrawalRecipient();
    error EthWithdrawalFailed();
    error ZeroRewardAmount();

    /// @dev el alta se guarda aquí, pero miramos el permiso cada vez por si han baneado al jugador
    /// @param player dirección del jugador que se quiere comprobar
    modifier onlyRegisteredAndAllowed(address player) {
        if (bytes(_players[player].nickname).length == 0) {
            revert PlayerNotRegistered(player);
        }
        if (!whitelist.isAllowed(player)) {
            revert PlayerNotAllowed(player);
        }
        _;
    }

    /// @notice los contratos y el umbral quedan fijados al desplegar el juego
    /// @param tokenAddress dirección del token ya desplegado
    /// @param whitelistAddress dirección de la lista de permisos ya desplegada
    /// @param threshold umbral en wei, si vale cero se retira en cada cambio
    constructor(address tokenAddress, address whitelistAddress, uint256 threshold) Ownable(msg.sender) {
        if (tokenAddress.code.length == 0) {
            revert InvalidDependency(tokenAddress);
        }
        if (whitelistAddress.code.length == 0) {
            revert InvalidDependency(whitelistAddress);
        }

        token = JoyfeToken(tokenAddress);
        whitelist = JoyfeWhitelist(whitelistAddress);
        withdrawalThreshold = threshold;
    }

    /// @notice da permiso desde el juego, la lista es la que guarda el cambio
    /// @param player dirección a la que se quiere dar permiso
    function allowPlayer(address player) external onlyOwner {
        whitelist.allowPlayer(player);
    }

    /// @notice pide a la lista que bloquee al jugador sin borrar su perfil
    /// @param player dirección que se quiere banear
    function banPlayer(address player) external onlyOwner {
        whitelist.banPlayer(player);
    }

    /// @notice guarda el alias y la fecha de alta de quien ya tiene permiso para jugar
    /// @param nickname alias que elige el jugador, no puede quedar vacío
    function register(string calldata nickname) external {
        if (!whitelist.isAllowed(msg.sender)) {
            revert PlayerNotAllowed(msg.sender);
        }
        if (bytes(_players[msg.sender].nickname).length != 0) {
            revert PlayerAlreadyRegistered(msg.sender);
        }
        if (bytes(nickname).length == 0) {
            revert EmptyNickname();
        }

        _players[msg.sender] = Player({nickname: nickname, registeredAt: block.timestamp, itemsPurchased: 0});
        emit PlayerRegistered(msg.sender, nickname);
    }

    /// @notice cambia el eth envado por joy y manda el saldo al propietario cuando toca
    function swap() external payable nonReentrant onlyRegisteredAndAllowed(msg.sender) {
        if (msg.value == 0) {
            revert ZeroEthAmount();
        }

        // como eth y joy usan 18 decimales, no hace falta ajustar las unidades al multiplicar
        uint256 joyAmount = msg.value * JOY_PER_ETH;
        token.mint(msg.sender, joyAmount);
        emit TokensSwapped(msg.sender, msg.value, joyAmount);
        _checkWithdrawal();
    }

    /// @notice añade un ítem que se puede comprar desde que se crea
    /// @param itemId identificador mayor que cero y que todavía no se ha usado
    /// @param name nombre que se verá en el catálogo, no puede quedar vacío
    /// @param price precio en las unidades mínimas de joy, mayor que cero
    /// @param stock cuántas unidades habrá al principio, tiene que haber al menos una
    function createItem(uint256 itemId, string calldata name, uint256 price, uint256 stock) external onlyOwner {
        if (itemId == 0 || bytes(name).length == 0 || price == 0 || stock == 0) {
            revert InvalidItemData();
        }
        if (_items[itemId].id != 0) {
            revert ItemAlreadyExists(itemId);
        }

        _items[itemId] = Item({id: itemId, name: name, price: price, stock: stock, active: true});
        emit ItemCreated(itemId, name, price, stock);
    }

    /// @notice sirve para parar o reanudar las compras de un ítem sin borrarlo del catálogo
    /// @param itemId identificador del ítem
    /// @param active true para ponerlo a la venta si queda stock
    function setItemActive(uint256 itemId, bool active) external onlyOwner {
        Item storage item = _getExistingItem(itemId);
        item.active = active;
        emit ItemActiveUpdated(itemId, active);
    }

    /// @notice compra una unidad con los joy que el jugador autorizó antes con `approve` en el token
    /// @param itemId identificador del ítem que se quiere comprar
    function buyItem(uint256 itemId) external onlyRegisteredAndAllowed(msg.sender) {
        Item storage item = _getExistingItem(itemId);
        if (!item.active) {
            revert ItemInactive(itemId);
        }
        if (item.stock == 0) {
            revert ItemOutOfStock(itemId);
        }

        _inventories[msg.sender].push(itemId);
        _players[msg.sender].itemsPurchased += 1;
        item.stock -= 1;

        // si no se puede cobrar, se deshacen tambien la compra y el cambio de stock
        uint256 price = item.price;
        if (!token.transferFrom(msg.sender, address(this), price)) {
            revert TokenTransferFailed();
        }
        emit ItemPurchased(msg.sender, itemId, price);
    }

    /// @notice sirve para dar joy extra a un jugador registrado que sigue teniendo permiso
    /// @param player dirección a la que le llegan los joy
    /// @param amount cantidad mayor que cero en unidades mínimas de joy
    function rewardPlayer(address player, uint256 amount) external onlyOwner onlyRegisteredAndAllowed(player) {
        if (amount == 0) {
            revert ZeroRewardAmount();
        }

        token.mint(player, amount);
        emit PlayerRewarded(player, amount);
    }

    /// @notice consulta el alias, cuándo se dio de alta y cuántos ítems ha comprado
    /// @param player dirección del jugador que se quiere consultar
    /// @return perfil del jugador, vacío si aún no se ha registrado
    function getPlayer(address player) external view returns (Player memory) {
        return _players[player];
    }

    /// @notice sirve para ver qué ha comprado el jugador
    /// @param player dirección del jugador que se quiere consultar
    /// @return lista con un identificador por unidad, aunque se repita
    function getInventory(address player) external view returns (uint256[] memory) {
        return _inventories[player];
    }

    /// @notice sirve para ver el precio, el stock y si el ítem sigue activo
    /// @param itemId identificador del ítem que se quiere consultar
    /// @return ficha completa del ítem
    function getItem(uint256 itemId) external view returns (Item memory) {
        return _getExistingItem(itemId);
    }

    /// @dev espera al umbral para poder mandar todo el saldo de golpe al propietario
    function _checkWithdrawal() private {
        address payable recipient = payable(owner());
        if (recipient == address(0)) {
            revert NoWithdrawalRecipient();
        }

        uint256 balance = address(this).balance;
        if (balance < withdrawalThreshold) {
            return;
        }

        (bool success, ) = recipient.call{value: balance}("");
        if (!success) {
            revert EthWithdrawalFailed();
        }
        emit EthWithdrawn(recipient, balance);
    }

    /// @dev asi las consultas y las compras fallan igual si el ítem no existe
    /// @param itemId identificador del ítem que se quiere buscar
    /// @return item referencia al ítem original para poder cambiarlo cuando haga falta
    function _getExistingItem(uint256 itemId) private view returns (Item storage item) {
        item = _items[itemId];
        if (item.id == 0) {
            revert ItemNotFound(itemId);
        }
    }
}
