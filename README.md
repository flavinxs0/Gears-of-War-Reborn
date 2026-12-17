# Gears of War: Reborn

**Gears of War: Reborn** é uma reestruturação do port não oficial de *Gears of War* para Android. O projeto preserva a base do port original e reorganiza o launcher, a integração com Android e os ajustes de compatibilidade do runtime.

O trabalho de desempenho acompanha referências técnicas como DFD e OptXBOX. Os resultados variam conforme o aparelho, a GPU e o driver.

## Destaques da v0.0.1

- Launcher com identidade visual Reborn e interface em português.
- Opções de Sistema para exportar e remover logs e controlar o log detalhado.
- Áreas de gráficos e GPU/drivers reorganizadas, com opções de configuração e gerenciamento disponíveis conforme o suporte do dispositivo.
- Identificação da versão do aplicativo como `v0.0.1`.

## Download e requisitos

Baixe o APK na página de [Releases](https://github.com/flavinxs0/Gears-of-War-Reborn/releases/latest). O pacote é destinado a Android ARM64, Android 10 ou superior, com suporte a Vulkan.

O jogo não está incluído. É necessária uma cópia própria dos arquivos de *Gears of War* para Xbox 360.

## Compilação no Linux

A compilação requer Android SDK Platform 34, Build Tools 36.0.0, NDK 27.2.12479018, CMake 3.31.6, Ninja e Python 3.

```bash
XPORT_GAME=gears_of_war bash tools/build-android-linux.sh
XPORT_GAME=gears_of_war bash tools/build-apk-linux.sh
```

## Créditos e licenças

- **Port Android original:** [Jauidev](https://github.com/Jauidev/GearsRecomp).
- **Reestruturação Reborn e trabalho no launcher:** Flavio Nascimento, [@flavinxs0](https://github.com/flavinxs0).
- O projeto mantém componentes de terceiros em `third_party/`; cada componente conserva seus avisos e sua licença.

O código deste projeto é distribuído sob a [GNU GPL v3](LICENSE).

*Gears of War* e suas marcas pertencem aos respectivos titulares. Este projeto não é afiliado à Microsoft nem à Epic Games e não distribui conteúdo do jogo.
