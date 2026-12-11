# Datos del despliegue

Red testnet: Sepolia (Chain ID: 11155111)

EOA del despliegue (owner): `0x717601d1df7f3d0Eb30814C8cb0469458F4E1345`

|Contrato|Address|Verificado (enlace)|
|-|-|-|
|JoyfeToken|`0xAFA28Fcd9d2765A86485763feF25e94Ce8B3542e`|[Etherscan](https://sepolia.etherscan.io/address/0xAFA28Fcd9d2765A86485763feF25e94Ce8B3542e#code)|
|JoyfeWhitelist|`0xb1C693d8F9B01d1965e144AD091bD154bBcDc2EE`|[Etherscan](https://sepolia.etherscan.io/address/0xb1C693d8F9B01d1965e144AD091bD154bBcDc2EE#code)|
|JoyfeGame|`0xf3b5c8Cd9B1aC0982c9F13a326Ce7Dc309265429`|[Etherscan](https://sepolia.etherscan.io/address/0xf3b5c8Cd9B1aC0982c9F13a326Ce7Dc309265429#code)|

|Requisito|Prueba realizada|TX hash|
|-|-|-|
|F-1|Mint desde una cuenta no autorizada (revertido)|`0x1dfead19b432c711a33a1cb1507f13c25a953f3b83b32e6c6caf91107eaa5c76`|
|F-2|Permitir jugador desde JoyfeWhitelist|`0x1c12edd019b226d33005157de48866c44b1dd93763e0706ff9d42c69126c88e7`|
|F-2|Banear jugador|`0x7385665a91416c2faa3393ab9a7da2d069f0f4a427b4c58b011b1bea258627fa`|
|F-2|Intento de permitir jugador baneado (revertido)|`0x93eb0d9190f9583c47e7ab9689a7ef8130ebd4e7fa763e7aa76406dfec58cd06`|
|F-2|Desbanear jugador|`0xd2cca5ae3125026c32b4e5a6d3b52e1a285840337e937017fbfb6eb4ab443155`|
|F-2|Permitir jugador después de desbanearlo|`0x1bae175310a482d872638ef16f6f6545dc07266b8b4bbcc4d12c87fa33bd848c`|
|F-3|Banear jugador desde JoyfeGame|`0x728d37183f038a443d92fe3fab53e406d2c553fe544cdbbdbe02ddeb85c25193`|
|F-3|Permitir jugador desde JoyfeGame (mediante delegación)|`0x104586883c11599ead39f2fafa9e3cfc19fae599414a8f67cf8c5107eee0a5de`|
|F-3|Permitir jugador desde JoyfeGame (llamada directa)|`0x6748df08dc4c75f7d5d7af2481dc6cc598417758da63dbaf30fbc6258920b63a`|
|F-4|Registro de jugador baneado (revertido)|`0x715137e89d16d8dc44425e28ffb3b5fe6e5afaa2a9860d19f6188471bc67fcd6`|
|F-4|Registro correcto del jugador jugadorTest|`0x3ede5d103c95585fd1a5d5e2057362bcc2825d98247aa08afb3834cce5a86802`|
|F-5|Segundo swap de 0,0005 ETH por 0,5 JOY (saldo de 0,5 a 1 JOY)|`0x0f77234ddfe8aca30604ab5cbe3b49520a31913b91adc4ae436d9a51febc588f`|
|F-6|Crear ítem Espada (ID 1, 10 JOY, stock 5)|`0x517d27cc26ded7a5f9fa24e755b4f7b15ea6cc9c406401bdfa7097b548a2b2ce`|
|F-6|Desactivar ítem|`0xe0451dc76acdabf8847690819ef8537f7249c2dcdf3d714733b663d68c5347f4`|
|F-6|Activar ítem|`0x0a882c93cdacc992dccb7eee35215e9d8694aae5a6cbe58a456cf8ff444e6bc1`|
|F-7|Autorizar gasto de 10 JOY con approve|`0xe3a26615db43aff0e8a287380af87a38e13b5fd75fbafe2f6d9b5629f110c383`|
|F-7|Comprar Espada (stock de 5 a 4, saldo de 101 a 91 JOY)|`0x1cf5ff8d56367195e49e8cffbf44dbf0d406c93437c3e0a68e6d551dfe478e3e`|
|F-8|Consultar perfil e inventario con getPlayer y getInventory|Sin TX propia (view). Compra que actualizó ambos datos: `0x1cf5ff8d56367195e49e8cffbf44dbf0d406c93437c3e0a68e6d551dfe478e3e`|
|F-9|Swap que alcanza el umbral y retira 0,001 ETH al owner|`0x0f77234ddfe8aca30604ab5cbe3b49520a31913b91adc4ae436d9a51febc588f`|
|F-10|Recompensar jugador con 100 JOY|`0xb0742ad487ceab2df8b93a44e1317f952a0e869b1d8370ea539b4b87e11589b0`|

## Configuración de compilación

* Solidity: `0.8.34+commit.80d5c536`
* EVM: `osaka`
* Optimización: desactivada
* Umbral de retirada: `1000000000000000` wei (0,001 ETH)

