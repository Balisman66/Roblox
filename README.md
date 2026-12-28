# Roblox

<p align="center">
  <img src="[URL_DEL_LOGO_DE_ROBLOX](https://upload.wikimedia.org/wikipedia/commons/1/1e/Roblox_Logo_2025.png?utm_source=commons.wikimedia.org&utm_campaign=index&utm_content=original)" alt="Logo de Roblox" width="150">
</p>

## Juego creado por comandos: Obby Extremo (`juego/`)

Obby de 3 checkpoints, 2 plataformas móviles, 7 monedas y una meta,
con lava que mata al tocarla y marcador (Coins / Etapa / Victorias).

- Código y mapa: `juego/src/` (Luau en `server/` y `client/`, mapa en `workspace/Map.model.json`)
- Archivo listo para abrir en Roblox Studio: **`juego/ObbyExtremo.rbxlx`**
- Recompilar tras cambiar el código:

  ```bash
  cd juego && rojo build -o ObbyExtremo.rbxlx
  ```

## Lanzar Roblox Studio en Linux (Wine/Vinegar)

Roblox Studio no es nativo de Linux. Se ejecuta con
[Vinegar](https://vinegarhq.org) (descarga su propio Wine «Kombucha»,
DXVK y Studio) sobre una pantalla virtual Xvfb —funciona sin GPU con
Mesa/llvmpipe—. Todo el procedimiento, paso a paso:

```bash
./instalar-y-lanzar.sh
```

Notas:

- La primera vez descarga ~1-2 GB (Wine + Studio + WebView2) y tarda
  varios minutos; la ventana muestra el progreso («Installing WebView»…).
- Studio pedirá iniciar sesión con una cuenta de Roblox. Sin cuenta no
  se puede publicar el juego en roblox.com, pero el `.rbxlx` local ya
  está creado y es jugable en modo Play dentro de Studio tras entrar.
- Renderer `D3D11` (OpenGL por software): con DXVK+llvmpipe Studio se
  cayó al cargar el login; con D3D11 quedó estable.
- En Ubuntu 24.04 el script aplica un parche menor a Vinegar 1.9.4
  (pide GTK 4.18; se baja a 4.14, su ventana de arranque solo usa
  widgets básicos).
- Para usarlo con pantalla real basta tener DISPLAY definido y omitir
  Xvfb; Vinegar se lanza con `vinegar run [archivo.rbxlx]`.
