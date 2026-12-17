# Aseprite para Android ARM64 em português brasileiro

Scripts de PowerShell para compilar localmente a [adaptação Android de cubeww](https://github.com/cubeww/aseprite-android/tree/e0bf1a7324845eb0729f443ae94e8274c99cd9c1). Este projeto comunitário é independente da equipe do Aseprite.

**Uso pessoal.** A [licença do Aseprite](https://github.com/aseprite/aseprite/blob/main/EULA.txt) permite compilar e modificar o editor para uso próprio ou para propor contribuições. A [FAQ oficial](https://www.aseprite.org/faq/#can-i-redistribute-aseprite) explica as restrições de distribuição. O repositório contém os scripts de compilação e a tradução com créditos. Cada pessoa gera o próprio APK no computador. Não disponibilize o APK em releases, artefatos de CI ou links de download.

## Como compilar

Use Windows x64 com PowerShell 7.2 ou mais recente, Git, CMake, Ninja, curl e tar disponíveis no terminal. Instale o Visual Studio 2022 com a carga de trabalho de desenvolvimento para desktop com C++ e o Windows SDK. Escolha um caminho curto, sem espaços, e reserve alguns gigabytes para os arquivos temporários.

Confira os [termos das ferramentas do Android](https://developer.android.com/studio/terms) e os termos das demais dependências antes de executar os scripts. A primeira execução baixa os fontes e submódulos, o OpenJDK 17, o SDK 35, o Build Tools 35.0.0, o NDK r27c e o [pacote Skia ARM64 do projeto comunitário](https://github.com/cubeww/aseprite-android/releases/tag/android-skia-arm64-v1). Os arquivos ZIP têm os hashes SHA-256 fixados em [prepare.ps1](prepare.ps1).

```powershell
git clone https://github.com/mercuryVM/aseprite-android-build.git ase-build
Set-Location ase-build
pwsh -NoProfile -File .\build.ps1
```

Para apenas baixar os fontes e preparar a tradução, execute `pwsh -NoProfile -File .\prepare.ps1 -SourcesOnly` na pasta do projeto.

O arquivo final fica em **`package/Aseprite-Android-arm64.apk`**. O script [verify.ps1](verify.ps1) confere a assinatura, o alinhamento, a arquitetura, os recursos e os métodos de integração com Android. Para repetir a verificação, execute `pwsh -NoProfile -File .\verify.ps1`.

## O que muda

- A revisão do editor está fixada em `e0bf1a7` do ramo `android-port`. O preparo seleciona `pt_BR` como idioma inicial e copia a tradução. Os fontes C++ e Java do editor permanecem como no projeto de origem.
- [compat.ps1](compat.ps1) recompila sete arquivos da biblioteca gráfica Skia com operações escalares para contornar uma falha da tradução de instruções ARM64 no emulador Android 11. O restante vem do pacote Skia verificado.
- A compilação Release usa API mínima 23, alvo 35 e alinhamento de 16 KB para a biblioteca nativa. Lua, WebP, WebSocket, notícias e atualizações automáticas ficam desabilitados.
- O pacote `org.aseprite.android` recebe uma assinatura gerada localmente. A chave em `signing/` é privada. O Windows protege a senha com DPAPI. Para atualizar o aplicativo, preserve a mesma chave e o acesso à conta do Windows. Outra chave impede a instalação por cima da versão anterior.

## Uso e testes

Use um aparelho com Android de 64 bits e suporte à arquitetura `arm64-v8a`. A interface de computador funciona melhor na horizontal. Arraste para desenhar, mantenha o toque para clicar com o botão direito, use dois dedos para mover a tela e faça uma pinça para ajustar o zoom. O seletor do Android permite abrir e salvar arquivos.

Uma compilação local de referência foi testada em emuladores Android 11 e 15 com tradução ARM64. No Android 11, o teste incluiu criar um sprite de 32 × 32 pixels, desenhar, desfazer, alterar o zoom, salvar e reabrir. O mesmo arquivo também abriu no Android 15. A compatibilidade com aparelhos físicos e versões anteriores do Android não foi verificada.

## Créditos

O editor é desenvolvido pela [Igara Studio e colaboradores](https://github.com/aseprite/aseprite). A adaptação Android usada neste projeto é de [cubeww](https://github.com/cubeww/aseprite-android/tree/android-port). A [tradução brasileira](locale/pt_BR.ini) deriva do projeto [aseprite/strings](https://github.com/aseprite/strings) e segue a [licença CC BY 4.0](locale/LICENSE.txt). Os [créditos](locale/CREDITOS.md) identificam os colaboradores e as alterações locais.
