# Resident Evil 4 Remake on RTX 3050, NVIDIA driver 621.35

[Português (Brasil)](#português-brasil)

> **Experimental.** If RE4 exits at startup, close it and the tester, then run [Restore-RE4Framegen.cmd](../tools/Restore-RE4Framegen.cmd) from the extracted `tools` folder. Launch normally through Steam afterwards. This recovery got RE4 running again with REFramework installed.

This recipe is for the **Steam version of Resident Evil 4 Remake**, an RTX 3050 desktop GPU and driver **621.35**. The v0.3.9 tester's automatic mode inferred DX11 from executable imports even though the installed game rendered in DX12. Its bundled NVSmooth30 0.1.0 did not generate frames in the measured run. None of the alternative DLSSG proxy names adds DLSS Frame Generation to an installation without the applicable game integration.

The setup uses **NVSmooth30 0.1.1** with the [621-series driver fix](https://github.com/ItsAdeline/NVSmooth30/pull/4). It checks the Steam installation and SHA-256 hashes, stages `version.dll` through the tester's backup journal, and preserves the REFramework loader. The backend is extracted from a verified ~169 MB [release archive](https://github.com/ShyVortex/OptiScaler-NR-PreSR-MFG/releases/tag/v0.9.90). The rest of that package stays out of the game directory. Other GPU and driver combinations have not been validated by this recipe.

## Install and launch

1. Close RE4. If **Keep framegen setup installed** is enabled in the tester, click **Stop + restore**, then close the tester.
2. In Steam, use **Resident Evil 4 → Manage → Browse local files** and copy the full path of `re4.exe`. From the current GitHub repository, get **Code → Download ZIP**, extract it, and open a terminal in the extracted folder.
3. Double-click [Install-RE4Framegen.cmd](../tools/Install-RE4Framegen.cmd) in the extracted `tools` folder and paste the executable path when prompted. The PowerShell command below does the same thing.
4. Open [NVIDIA Profile Inspector](https://github.com/Orbmu2k/nvidiaProfileInspector/releases), select **Resident Evil 4 / Biohazard 4**, set **Smooth Motion - Enable** to **On**, and apply. Record the previous value for restoration. Use the game's profile.
5. With Steam open and signed in, double-click [Launch-RE4Framegen.cmd](../tools/Launch-RE4Framegen.cmd) in the extracted `tools` folder each time you play. You can create a desktop shortcut to it. It applies the launch settings only to RE4. The DLL persists between sessions. The normal Steam Play button closed the game at startup in the observed setup.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\Setup-RE4Framegen.ps1 -Action Install
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\Setup-RE4Framegen.ps1 -Action Launch
```

## Verify and restore

- Check `nvsmooth30.log` next to the game. A new session should report `startup 0.1.1`, `dynamic lazy-table path`, and CUDA loads with `rc=0`. The owner saw **120 FPS**, and PresentMon recorded **120 presents/s**. About **61 FPS** were marked as displayed in that capture. Check displayed FPS with the game focused before treating a counter as proof of 2× at the display.
- If the game still closes after using **Launch**, close any remaining process normally and run [Restore-RE4Framegen.cmd](../tools/Restore-RE4Framegen.cmd). Keep the backups under `%LOCALAPPDATA%\Framegen DLL Tester\trials`. Restore the previous NVIDIA profile value separately.
- Use the **Launch** command for this recipe. The tester's **Open game** uses the normal Steam launch, and **F2** selects the older bundled sequence.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\Setup-RE4Framegen.ps1 -Action Status
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\Setup-RE4Framegen.ps1 -Action Restore
```

## Why RE4 can exit at startup

| Setting in `nvsmooth30.log` | Opening that worked | Opening that failed |
| --- | --- | --- |
| `OSD` | 0 | 1 |
| `D3D11Bridge` | 0 | 1 |
| `ForceVSync` | 0 | 1 |

NVSmooth30 0.1.1 successfully loaded CUDA kernels in both sessions. In the failure, the REFramework log stopped at `Creating dummy command queue` after the first rendered frame. After restoration it passed that point and created its test swapchain. Multiple launch settings differed, and a separate attempt also exited with REFramework temporarily disabled. The evidence points to a graphics startup compatibility problem in this setup. It does not identify an individual flag or mod as the cause.

Use `Launch-RE4Framegen.cmd` to get the three zero values above. If the log shows `1` for any of them after launching, check whether you used the normal Steam button, the tester, or an older shortcut. If the values are already zero and the game still exits, restore and play normally through Steam.

## Português Brasil

> **Experimental.** Se o RE4 fechar na abertura, feche o jogo e o tester e execute [Restore-RE4Framegen.cmd](../tools/Restore-RE4Framegen.cmd) na pasta `tools`. Depois, abra pela Steam. Essa recuperação fez o jogo voltar a abrir com o REFramework instalado.

Use esta receita para **Resident Evil 4 Remake na Steam**, **RTX 3050 desktop** e driver NVIDIA **621.35**. O jogo estava rodando em DX12, apesar de o modo Automático do tester v0.3.9 escolher DX11. A versão 0.1.0 do NVSmooth30 inclusa no tester não gerou quadros na medição. O script usa a **0.1.1**, que corrige o carregamento de CUDA nessa série de drivers, e cria backup restaurável.

1. Feche o RE4. Se **Keep framegen setup installed** estiver ligado, clique em **Stop + restore** e feche o tester.
2. Na Steam, abra **Resident Evil 4 → Gerenciar → Explorar arquivos locais** e copie o caminho completo de `re4.exe`.
3. No GitHub, baixe o ZIP em **Code → Download ZIP** e extraia. Abra [Install-RE4Framegen.cmd](../tools/Install-RE4Framegen.cmd) na pasta `tools` e cole o caminho quando solicitado.
4. No [NVIDIA Profile Inspector](https://github.com/Orbmu2k/nvidiaProfileInspector/releases), selecione **Resident Evil 4 / Biohazard 4**, mude **Smooth Motion - Enable** para **On** e aplique. Anote o valor anterior para poder restaurá-lo.
5. Deixe a Steam aberta e conectada e dê dois cliques em [Launch-RE4Framegen.cmd](../tools/Launch-RE4Framegen.cmd), na pasta `tools` extraída, sempre que for jogar. Você pode criar um atalho para ele na área de trabalho. Na configuração testada, o botão de jogar da Steam fechou o jogo na abertura com essa DLL.

Para conferir, procure `startup 0.1.1` e operações CUDA com `rc=0` no `nvsmooth30.log`. O usuário viu **120 FPS**, e o PresentMon registrou **120 apresentações por segundo**. Cerca de **61 FPS** foram marcados como exibidos na amostra. Meça FPS exibidos com o jogo em primeiro plano para confirmar a taxa na tela.

Na abertura que funcionou, o NVSmooth30 registrou `OSD=0 D3D11Bridge=0 ForceVSync=0`. Na falha, os três estavam em `1`. O CUDA carregou nas duas sessões. Na falha, o log do REFramework parou em `Creating dummy command queue`; após restaurar, passou desse ponto. Também houve uma falha sem REFramework em outra tentativa. Ainda não foi possível isolar uma opção ou um mod como causa.

Se o log mostrar alguma dessas três opções em `1`, confira se abriu pelo lançador da receita. Se já estiverem em `0` e o jogo continuar fechando, use [Restore-RE4Framegen.cmd](../tools/Restore-RE4Framegen.cmd) e abra pela Steam. Para desfazer o ajuste do driver, restaure o valor anterior no Profile Inspector. O **F2** volta à sequência de DLLs antigas do tester.
