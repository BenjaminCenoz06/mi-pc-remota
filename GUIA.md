# Mi PC en la MacBook

La PC hace todo el trabajo. La MacBook solo recibe video y envía teclado y trackpad.

## Instalar (una sola vez)

1. **PC:** ejecuta `instalar-pc.ps1`, acepta el permiso de administrador e inicia sesión en Tailscale. Anota la IP `100.x.x.x`.
2. **PC:** en el panel que se abre (`https://localhost:47990`), crea tu usuario y contraseña de Sunshine.
3. **MacBook** (macOS 13 o posterior): copia `instalar-mac.sh` a Descargas, abre Terminal y ejecuta `bash ~/Downloads/instalar-mac.sh`. Usa la misma cuenta de Tailscale.
4. **PC:** escribe en la sección PIN del panel el número que muestra la Mac.

Después solo tienes que abrir **Mi PC** en la MacBook.

## Teclas

| En la MacBook | En la PC |
|---|---|
| Cmd izquierdo + C, V, Z... | Ctrl + C, V, Z... |
| Cmd derecho | Tecla Windows |
| Option + Tab | Alt + Tab |
| Ctrl + Option + Shift + Q | Salir y volver a la Mac |
| Ctrl + Option + Shift + S | Ver fps, latencia y pérdidas |

## Si algo no va fluido

- **En casa:** usa WiFi de 5 GHz o 6 GHz en la Mac y deja la PC conectada por cable.
- **Fuera de casa:** baja `CALIDAD_FUERA` en `~/.mi-pc.conf`. Debe quedar por debajo de la velocidad de *subida* del internet de tu casa.
- **La PC debe estar encendida** y sin suspender.
