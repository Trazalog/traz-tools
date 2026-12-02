"""Puente liviano de un puerto local a otro (por defecto 8290 -> 8301).

Para qué: el Dnato local del PM consulta al integrador en 127.0.0.1:8290 (por
ejemplo, para saber a qué empresa de AssetPlanner pertenece quien entra). En la
prueba manual de los agentes ese integrador suele estar apagado, y la copia de
prueba (8301) ya tiene los mismos servicios. En vez de prender otra máquina
Java (~1 GB), este puente reenvía 8290 a la copia: ocupa unos pocos MB.

Se corre en: terminal local. Lo prende y lo apaga levantar.sh; no hace falta
correrlo a mano. Si el integrador del PM ya está escuchando en 8290, no se usa.

    python puente.py [puerto_escucha] [puerto_destino]
"""
from __future__ import annotations

import asyncio
import sys


async def _pasar(r: asyncio.StreamReader, w: asyncio.StreamWriter) -> None:
    try:
        while datos := await r.read(65536):
            w.write(datos)
            await w.drain()
    except (ConnectionError, asyncio.CancelledError):
        pass
    finally:
        try:
            w.close()
        except Exception:
            pass


def atender(destino: int):
    async def _conexion(r_cli: asyncio.StreamReader, w_cli: asyncio.StreamWriter) -> None:
        try:
            r_dst, w_dst = await asyncio.open_connection("127.0.0.1", destino)
        except OSError:
            w_cli.close()
            return
        await asyncio.gather(_pasar(r_cli, w_dst), _pasar(r_dst, w_cli))
    return _conexion


async def main(escucha: int, destino: int) -> None:
    servidor = await asyncio.start_server(atender(destino), "127.0.0.1", escucha)
    print(f"Puente 127.0.0.1:{escucha} -> 127.0.0.1:{destino}", flush=True)
    async with servidor:
        await servidor.serve_forever()


if __name__ == "__main__":
    a = sys.argv[1:]
    asyncio.run(main(int(a[0]) if a else 8290, int(a[1]) if len(a) > 1 else 8301))
