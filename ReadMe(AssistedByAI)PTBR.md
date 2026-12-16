# Rustudio Fork (`arm64-v8a` & Linux Mint XFCE) — Mudanças, Status e Roadmap

Documentação das modificações aplicadas ao fork do **Rustudio (v0.11.2)**, recursos já confirmados na base, próximos passos planejados e o que a arquitetura `arm64-v8a` destrava no Android.

## 1. Mudanças e Adições no Fork

| Área | Arquivos Principais | O que foi feito | Status |
| :--- | :--- | :--- | :--- |
| Compatibilidade 32/64-bit | `crates/rustudio-engine/src/domains/services.rs` | Ajuste `Value::Integer(id as _)` para compilar e rodar tanto em `armeabi-v7a` (`i32`) quanto em `arm64-v8a` (`i64`) | Compilado e testado |
| Collision Groups Event | `crates/rustudio-engine/src/domains/world_groups.rs` | Disparo de `PhysicsService.CollisionGroupCollidableChanged` dentro de `CollisionGroupSetCollidable` | Compilado e testado |
| Device Simulator Service | `crates/rustudio-engine/src/domains/testing.rs`, `testing_studio.rs` | Implementação dos 17 métodos de `StudioDeviceSimulatorService` (`CreateDeviceAsync`, `GetDeviceInfoAsync`, `GetDeviceListAsync`, `SetDeviceAsync`, `Get/SetOrientation`, `Resolution`, `PixelDensity`, `ScalingMode`, `StopSimulationAsync`, etc.) e evento `ConfigurationChanged` | Compilado e testado |
| Playtest Pause / Resume | `crates/rustudio-player/src/play.rs`, `src/app.rs`, `src/studio_ribbon.rs`, `src/mobile_ui.rs` | Campo `paused` em `PlaySession`, pausa de `play_tick` / `play_tick_hidden`, botão na ribbon e botão `⏸` / `▶` na UI mobile | Compilado e testado |
| Terrain Palette Editor | `plugins/TerrainPaletteEditor/init.server.luau`, `src/plugin_host/{source.rs, builtin_lazy.rs, glue.rs}` | Plugin built-in para editar as cores de materiais (`MaterialColors`) do `Terrain` | Compilado e testado |
| LightGuides | `plugins/LightGuides/init.server.luau`, `src/plugin_host/{source.rs, builtin_lazy.rs, glue.rs}` | Plugin built-in com `WireframeHandleAdornment` para mostrar alcance e cone de `PointLight`, `SpotLight` e `SurfaceLight` ao selecionar luzes | Compilado e testado |
| Show Orientation Indicator | `crates/rustudio-render/src/adorn.rs`, `src/app.rs`, `src/explorer.rs`, `src/viewport.rs` | Toggle no menu de contexto do Explorer para desenhar setas de orientação local (Front `-Z` em azul, Right `+X` em vermelho, Top `+Y` em verde) em `BasePart` e `Model` | Em build atual |

*(Nota de teste: caso execute `cargo test` no Linux, atualizar o teste de item desabilitado em `src/explorer.rs` que usava `"Show Orientation Indicator"` para usar `"Convert to Package"`.)*

## 2. Recursos Confirmados na Base v0.11.2

Durante a inspeção do código-fonte (em alguns pontos mais atualizado que `docs/ENGINE-GAPS.md` e `docs/UI-PARITY.md`), os seguintes recursos já estavam presentes:

* **Renderização**: `Soft SpotLight` (`lightgrid.rs`), material `Glass` (`GlassTransparentFS` em `shader.wgsl`), bolha do `ForceField` (`effects.rs` e addon *Enhanced ForceField* em `forcefield.rs`), e `Show Welds` (`src/viewport.rs`).
* **Modelagem & UI**: `Solid Modeling` (`Union`, `Intersect`, `Negate`, `Separate`) no Explorer e na aba/barra mobile (`src/explorer.rs`, `src/mobile_ui.rs`).
* **APIs de Script & Terreno**: `GuiObject.TouchTap`, `TextService:GetTextSize` / `GetTextBoundsAsync`, `Terrain:FillBlock`, `WriteVoxels`, `ReadVoxels`, `SetCell` e suporte a água em `WorldRoot:Raycast` (`ignore_water`).

## 3. Planejamento — O que Falta

### Itens Modestos / Médios (Próximos Passos)

1. **Menu de contexto próprio para Serviços no Explorer (`src/explorer.rs`)**: separar ações específicas de serviços (`Show Services…`, `Hide Service`, etc.) em vez de reutilizar o menu de `Part`.
2. **Atenuação de luzes locais de perto (`lightcap-real`)**: ajustar o shader/lightgrid para aproximar o brilho de `PointLight` e `SpotLight` a poucos studs de distância do padrão do Roblox Studio.
3. **Botão de reset de `Scale` em `Model` nas Properties**: adicionar o ícone de reset (`↶`) ao lado da propriedade `Scale` de modelos.
4. **Refinos de UI Mobile**: melhorar ergonomia de painéis como `Command Bar` e `Output` em telas pequenas/toque.

### Itens Difíceis (Impacto da Mudança para `arm64-v8a`)

A migração do Android 32-bit (`armeabi-v7a`) para **64-bit (`arm64-v8a`)** remove o teto de \~2–3 GB de espaço de endereçamento virtual e melhora o throughput de CPU (NEON 64-bit), destravando ou estabilizando recursos pesados:

* **Viáveis / Muito mais estáveis em `arm64-v8a`**:

  * **Lugares grandes com `StreamingEnabled`, `EditableMesh` e `EditableImage`**: alocação de malhas editáveis, texturas RGBA8 e chunks de terreno sem crashes por falta de endereço de memória.
  * **`Server Authority` (rollback/resimulação) e `Server & Clients` local**: histórico de snapshots de física e execução paralela de servidor + cliente com folga de RAM.
  * **`VideoFrame` (Opus + vídeo) e pós-processamento (`UIBlur`, `Bloom`, `Glass`)**: decodificação e buffers de textura em resoluções maiores.
  * **Plugins 3D pesados (`LayeredClothingEditor` e `AvatarCompatibilityPreviewer`)**: deformação de cages (`WrapLayer`/`WrapTarget`) e preview de animações/rigs.

* **Limitações estruturais (independem de 32 vs 64 bits)**:

  * **Multi-janela nativa no Android**: janelas separadas do desktop precisam continuar adaptadas como painéis ou abas internas na mesma Activity.
  * **Serviços exclusivos da nuvem Roblox**: `DataStore` online real, `MaterialGenerator` / `TextureGenerator` por IA, `Convert to Package` na nuvem e `Team Create` completo nos servidores da Roblox (`DraftsWidget`).
  * **Sistemas abertos do motor**: máquinas de estado completas no Animation Graph e pass separado de IK de membros no retargeting.

## 4. Referência Rápida de Build

* **Android (`arm64-v8a`)**: compilado via GitHub Actions (`android-build`).
* **Linux Mint XFCE (`x86_64`)**:
  * Dependências: `sudo apt update && sudo apt install -y pkg-config libasound2-dev libudev-dev build-essential git curl`
  * Rust stable: `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh`
  * Instalação no menu do XFCE: rodar `./install.sh` na raiz do fork (ou extrair o artifact `rustudio-linux-x86_64.tar.gz` do GitHub Actions e rodar `./install.sh`).