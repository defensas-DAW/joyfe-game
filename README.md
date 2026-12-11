# JoyfeGame

## Contratos

### JoyfeToken:

JoyfeToken lleva los saldos en JOY, la moneda que usamos en el juego. Al principio no hay tokens. La única dirección que puede crear más es la de JoyfeGame, una vez que le damos permiso.

### JoyfeWhitelist:

Aquí guardamos quién puede jugar y quién está baneado. Si el dueño de la lista le quita el baneo a alguien, todavia hay que volver a darle permiso para que pueda jugar.

### JoyfeGame:

Es donde el jugador se registra, cambia ETH por JOY y compra ítems del catálogo. Cada compra queda apuntada en su inventario.

## Comunicación entre contratos:

Cuando desplegamos JoyfeGame, le pasamos las direcciones de los otros dos contratos. El juego mira en JoyfeWhitelist si el jugador tiene permiso. Los dueños de ambos contratos autorizan al juego con `setGame` para que pueda cambiar permisos y pedir que se creen JOY.

Para comprar un ítem, el jugador primero aprueba el gasto en JoyfeToken y luego el juego le cobra el precio en JOY.

## Retirada automatica de ETH:

Por cada ETH que cambias recibes 1.000 JOY. Después de cada cambio, el juego mira cuánto ETH lleva acumulado. En cuanto alcanza el mínimo que pusimos al desplegar el contrato, manda todo el saldo al propietario. Si falla el envio, se deshace el cambio entero.

Para probarlo en Sepolia puse el mínimo en 0,001 ETH. En producción lo pondría en 10 ETH.

## Recompensas (función extra):

La idea es que el dueño del juego pueda darle unos JOY extra a un jugador que ya esté registrado y siga teniendo permiso (para motivarles y eso). Elige la cantidad, que tiene que ser mayor que cero, y JoyfeGame le pide a JoyfeToken que cree esos tokens. Los JOY van directos al saldo del jugador.
