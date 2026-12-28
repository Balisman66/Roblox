#!/usr/bin/env python3
"""Descarga un place de Roblox (.rbxl/.rbxlx) desde su link, por CLI.

Unica dependencia: Python 3 (solo libreria estandar, sin pip).

Autenticacion (Roblox la exige y solo autoriza places propios, con
permiso de edicion o *uncopylocked*), en este orden:
  1. ROBLOX_API_KEY: API key de Open Cloud con scope legacy-asset:manage
     -> https://apis.roblox.com/asset-delivery-api/v1/assetId/{placeId}
  2. ROBLOSECURITY: cookie de tu cuenta (legado, no recomendado)
     -> https://assetdelivery.roblox.com/v2/assetId/{placeId}

Nunca se suben contrasenas ni cookies a git: van solo en variables de entorno.
"""
import argparse
import gzip
import hashlib
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

PLACE_RE = re.compile(
    r"(?:/games/|/places/|placeId=|assetId=)(\d+)(?:/([A-Za-z0-9\-_]+))?"
)


def extraer_place(texto):
    """Acepta link de roblox.com, un placeId pelado o assetId=..."""
    texto = texto.strip()
    if texto.isdigit():
        return texto, ""
    match = PLACE_RE.search(texto)
    if not match:
        raise ValueError(f"no se encontro un placeId en: {texto!r}")
    return match.group(1), match.group(2) or ""


def slug(texto, place_id):
    texto = re.sub(r"[^A-Za-z0-9\-_]+", "-", texto).strip("-")
    return texto or place_id


def pedir_json(url, cabeceras):
    peticion = urllib.request.Request(
        url, headers={**cabeceras, "Accept": "application/json"}
    )
    with urllib.request.urlopen(peticion, timeout=60) as respuesta:
        return json.loads(respuesta.read().decode("utf-8"))


def ubicacion_descarga(place_id, version):
    """Devuelve la URL temporal del CDN segun la credencial disponible."""
    api_key = os.environ.get("ROBLOX_API_KEY", "").strip()
    cookie = os.environ.get("ROBLOSECURITY", "").strip()
    sufijo_version = f"/version/{version}" if version else ""
    if api_key:
        url = (
            "https://apis.roblox.com/asset-delivery-api/v1"
            f"/assetId/{place_id}{sufijo_version}"
        )
        datos = pedir_json(url, {"x-api-key": api_key})
    elif cookie:
        cookie = cookie.removeprefix(".ROBLOSECURITY=").strip()
        url = f"https://assetdelivery.roblox.com/v2/assetId/{place_id}{sufijo_version}"
        datos = pedir_json(url, {"Cookie": f".ROBLOSECURITY={cookie}"})
    else:
        sys.stderr.write(
            "Falta autenticacion. Define UNA de estas variables (nunca la subas a git):\n"
            "  ROBLOX_API_KEY  API key de Creator Dashboard con scope legacy-asset:manage\n"
            "  ROBLOSECURITY   cookie de tu cuenta (metodo legado)\n"
        )
        raise SystemExit(2)
    errores = datos.get("errors") or []
    if errores:
        detalle = "; ".join(str(e.get("message", e)) for e in errores)
        raise RuntimeError(
            f"Roblox rechazo la descarga: {detalle}. "
            "Tu cuenta solo puede bajar places propios, con permiso de "
            "edicion o uncopylocked."
        )
    if datos.get("location"):
        return datos["location"]
    ubicaciones = datos.get("locations") or []
    if ubicaciones and ubicaciones[0].get("location"):
        return ubicaciones[0]["location"]
    raise RuntimeError(f"Roblox no devolvio ubicacion de descarga: {datos!r}")


def descargar(url_cdn, destino_tmp):
    """Descarga sin reenviar la credencial al CDN; devuelve (bytes, sha256)."""
    if not url_cdn.startswith("https://"):
        raise RuntimeError(f"ubicacion no HTTPS, se rechaza: {url_cdn[:80]}")
    peticion = urllib.request.Request(url_cdn, headers={"Accept-Encoding": "gzip"})
    resumen = hashlib.sha256()
    total = 0
    with urllib.request.urlopen(peticion, timeout=120) as respuesta:
        fuente = respuesta
        if "gzip" in (respuesta.headers.get("Content-Encoding") or ""):
            fuente = gzip.GzipFile(fileobj=respuesta)
        with open(destino_tmp, "wb") as salida:
            while True:
                bloque = fuente.read(1024 * 256)
                if not bloque:
                    break
                salida.write(bloque)
                resumen.update(bloque)
                total += len(bloque)
    return total, resumen.hexdigest()


def extension_real(ruta):
    with open(ruta, "rb") as fichero:
        magia = fichero.read(8)
    if magia.startswith(b"<roblox!"):
        return ".rbxl"
    if magia.startswith(b"<roblox"):
        return ".rbxlx"
    return ""


def mensaje_error(error):
    try:
        cuerpo = error.read().decode("utf-8", "replace")
        datos = json.loads(cuerpo)
        return datos["errors"][0]["message"]
    except Exception:
        return str(error)


def main():
    parser = argparse.ArgumentParser(
        description="Descarga un place de Roblox a .rbxl/.rbxlx desde su link."
    )
    parser.add_argument(
        "enlace", help="link https://www.roblox.com/games/<placeId>/... o placeId pelado"
    )
    parser.add_argument("-o", "--output", help="archivo de salida (defecto: rbxl/<slug>.rbxl)")
    parser.add_argument("--version", type=int, help="version del place a descargar")
    parser.add_argument("--force", action="store_true", help="sobrescribir la salida si existe")
    args = parser.parse_args()

    try:
        place_id, nombre = extraer_place(args.enlace)
    except ValueError as exc:
        sys.stderr.write(f"Error: {exc}\n")
        return 2

    verb = f"-v{args.version}" if args.version else ""
    if args.output and not Path(args.output).is_dir():
        destino = Path(args.output)
    else:
        carpeta = Path(args.output) if args.output else Path(__file__).parent / "rbxl"
        destino = carpeta / f"{slug(nombre, place_id)}{verb}"

    temporal = destino.with_name(destino.name + ".part")
    try:
        url_cdn = ubicacion_descarga(place_id, args.version)
        destino.parent.mkdir(parents=True, exist_ok=True)
        total, sha256 = descargar(url_cdn, temporal)
        extension = extension_real(temporal)
        if not extension:
            temporal.unlink(missing_ok=True)
            sys.stderr.write("Error: la respuesta de Roblox no es un place (.rbxl/.rbxlx).\n")
            return 1
        if destino.suffix not in (".rbxl", ".rbxlx"):
            destino = destino.with_suffix(extension)
        elif destino.suffix != extension:
            sys.stderr.write(f"Aviso: el contenido es {extension}, se ajusta la extension.\n")
            destino = destino.with_suffix(extension)
        if destino.exists() and not args.force:
            temporal.unlink(missing_ok=True)
            sys.stderr.write(f"Error: ya existe {destino} (usa --force para sobrescribir).\n")
            return 1
        os.replace(temporal, destino)
    except urllib.error.HTTPError as error:
        temporal.unlink(missing_ok=True)
        sys.stderr.write(
            f"Error HTTP {error.code} de Roblox: {mensaje_error(error)}\n"
            "Roblox solo autoriza esta descarga si tu cuenta/clave tiene acceso de\n"
            "edicion a ese place o el place esta uncopylocked.\n"
        )
        return 1
    except (urllib.error.URLError, TimeoutError) as error:
        temporal.unlink(missing_ok=True)
        sys.stderr.write(f"Error de red: {error}\n")
        return 1
    except RuntimeError as error:
        temporal.unlink(missing_ok=True)
        sys.stderr.write(f"Error: {error}\n")
        return 1

    print(f"Descargado: {destino} ({total} bytes, sha256 {sha256})")
    print("Abrir con: vinegar run <archivo>  o en Roblox Studio: File > Open from File")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
