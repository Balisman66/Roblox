Carpeta RBXL: destino de las descargas (una vez que las bajes con tu cuenta).

- MANIFIESTO.txt: todos los places verificados (landscapes + mineria/montanas).
- ids.txt: un placeId por linea, para bajarlos en bucle con descargar-rbxl.py.
- Los .rbxl NO van a git (licencia uncopylocked = copiar en Studio, no
  redistribuir el archivo). Por eso .gitignore excluye RBXL/*.rbxl*.
- Descarga (en tu terminal, con tu cookie, nunca pegada en chat ni en git):
    export ROBLOSECURITY='<tu-cookie>'
    while read id; do ./descargar-rbxl.py -o RBXL "https://www.roblox.com/games/$id"; done < RBXL/ids.txt
  # o places propios con API key: ROBLOX_API_KEY='<clave legacy-asset:manage>'
- Abrir: vinegar run RBXL/<archivo>.rbxl   (o File > Open from File en Studio)
