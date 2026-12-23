# Professional Photo Editor (PPE)

Agente de edição fotográfica que usa o **Claude** para analisar fotografias RAW e editá-las no **Adobe Lightroom Classic** ou no **Adobe Lightroom**, com base num perfil estético definido por imagens de referência.

> Branch `main`: **Windows + Adobe Lightroom / Lightroom Classic**.
> A variante para Arch Linux + LightCraft fica em outro branch.

---

## Sumário

1. [Como funciona](#como-funciona)
2. [Estrutura do repositório](#estrutura-do-repositório)
3. [Requisitos](#requisitos)
4. [Instalação](#instalação)
   - [Passo 1: Instalar o Claude](#passo-1-instalar-o-claude)
   - [Passo 2: Obter o projeto](#passo-2-obter-o-projeto)
   - [Passo 3A: MCP para Lightroom Classic (recomendado)](#passo-3a-mcp-para-lightroom-classic-recomendado)
   - [Passo 3B: Conector para Adobe Lightroom (nuvem)](#passo-3b-conector-para-adobe-lightroom-nuvem)
   - [Passo 4: Verificar a instalação](#passo-4-verificar-a-instalação)
5. [Como usar](#como-usar)
6. [Perfil estético e referências](#perfil-estético-e-referências)
7. [Regras de segurança dos arquivos](#regras-de-segurança-dos-arquivos)
8. [Solução de problemas](#solução-de-problemas)
9. [Limitações conhecidas](#limitações-conhecidas)

---

## Como funciona

```
Fotografias RAW ──► Claude (agente PPE) ──► MCP do Lightroom ──► Lightroom Classic / Lightroom
                         │                                                │
         references/ + STYLE_PROFILE.md                         Exportação JPEG (sRGB, q≥95)
```

Fluxo do agente (definido em `prompts/photo-editor.md`):

1. **Análise**: examina cada foto, os metadados, a exposição, as cores, o contraste e o ruído, e compara tudo com o perfil estético.
2. **Plano de edição**: propõe os ajustes, com justificativa, e **espera sua autorização**.
3. **Edição**: aplica os ajustes no Lightroom pelo MCP ou, sem MCP, orienta você a aplicá-los manualmente (*modo orientado*).
4. **Controle de qualidade**: compara o resultado com o original e com as referências.
5. **Entrega**: exporta em JPEG para `{data}-{ministro}-{nome-do-culto}\editadas\`.

Cada foto é analisada individualmente. O agente não aplica um preset igual para todas.

---

## Estrutura do repositório

| Caminho | Conteúdo |
|---|---|
| `prompts/photo-editor.md` | Prompt principal do agente: papel, processo, regras e formato de entrega. |
| `STYLE_PROFILE.md` | Perfil estético: exposição, cor, curva, luz, nitidez e ajustes sugeridos para o Lightroom. |
| `references/` | Imagens de referência aprovadas que definem o padrão visual. |
| `inputs/photos/` | Pasta sugerida para os RAWs a editar (o conteúdo não é versionado). |
| `outputs/` | Diagnósticos, prévias e exportações geradas pelo agente. |
| `docs/teste-windows.md` | Roteiro de validação no Windows (instalação, fluxo, exportação e integridade dos RAWs). |
| `README.md` | Este documento. |

---

## Requisitos

| Item | Versão / observação |
|---|---|
| Windows | 10 ou 11, 64 bits |
| Adobe Lightroom Classic | **14 ou superior** (para o MCP recomendado), com um catálogo aberto |
| *ou* Adobe Lightroom (nuvem) | Assinatura Creative Cloud ativa |
| Claude | **Claude Code** (terminal) *ou* **Claude Desktop** |
| Node.js | **18 ou superior** (LTS), necessário para rodar o MCP via `npx` |
| Git | Opcional, para clonar o repositório |

---

## Instalação

### Passo 1: Instalar o Claude

Escolha **uma** das opções:

- **Claude Desktop** (mais simples para quem não usa terminal): baixe em <https://claude.ai/download> e faça login.
- **Claude Code** (terminal): no PowerShell, rode:
  ```powershell
  irm https://claude.ai/install.ps1 | iex
  claude
  ```
  No primeiro `claude`, faça login com sua conta.

Instale também o **Node.js LTS** em <https://nodejs.org> e confira no PowerShell:

```powershell
node --version   # deve mostrar v18 ou superior
npx --version
```

### Passo 2: Obter o projeto

```powershell
cd $HOME\Documents
git clone <url-do-repositorio> photoeditor-agent
cd photoeditor-agent
```

Sem Git, baixe o ZIP do repositório e extraia em `Documentos\photoeditor-agent`.

### Passo 3A: MCP para Lightroom Classic (recomendado)

Usamos o servidor comunitário **[Lightroom MCP](https://github.com/goodmorningcode/lightroom-mcp)** (pacote `@arc-photo/lightroom-mcp`, licença MIT). Ele roda **localmente**: um plugin dentro do Lightroom Classic conversa com o servidor MCP, e os RAWs não saem do computador. Só as **prévias** que o agente analisa são enviadas ao Claude, como acontece com uma imagem anexada numa conversa.

> ⚠️ O projeto **não é oficial da Adobe**. O pacote npm traz um executável pré-compilado (`lightroom-mcp.exe`), não o código-fonte.
>
> **Versão fixada: `1.3.1`.** Os comandos abaixo usam essa versão para que uma atualização do pacote não mude o comportamento do agente sem aviso. Para atualizar, teste a nova versão (ver `docs/teste-windows.md`) e só depois troque o número em todos os comandos.

1. **Abra o Lightroom Classic** com o catálogo de trabalho carregado.

2. **Registre o MCP no Claude:**

   **Claude Code** (PowerShell, dentro da pasta do projeto):
   ```powershell
   claude mcp add --scope user lightroom-mcp -- cmd /c npx -y @arc-photo/lightroom-mcp@1.3.1
   ```
   > No Windows, o `cmd /c` é necessário para que o `npx` seja encontrado. Não use WSL: o Lightroom Classic roda no Windows nativo.

   **Claude Desktop**, opção 1: baixe o arquivo `lightroom-mcp.mcpb` da versão **1.3.1** na página de [*Releases*](https://github.com/goodmorningcode/lightroom-mcp/releases/tag/v1.3.1) do projeto, abra-o e clique em **Instalar**. Não use o link *latest*, porque ele instala outra versão.

   **Claude Desktop**, opção 2: abra *Configurações → Desenvolvedor → Editar configuração* (o arquivo fica em `%APPDATA%\Claude\claude_desktop_config.json`) e adicione:
   ```json
   {
     "mcpServers": {
       "lightroom-mcp": {
         "command": "cmd",
         "args": ["/c", "npx", "-y", "@arc-photo/lightroom-mcp@1.3.1"]
       }
     }
   }
   ```
   Depois, feche o Claude Desktop **completamente** (inclusive pela bandeja do sistema) e abra-o de novo.

3. **Ative o plugin no Lightroom Classic:** em *Arquivo → Gerenciador de plug-ins* (*File → Plug-in Manager*), confirme que o **Lightroom MCP** está ativo. Após a primeira instalação, **reinicie o Lightroom Classic** uma vez.

4. **Ative as opções de segurança do plugin.** Em *Arquivo → Gerenciador de plug-ins → Lightroom MCP*, seção *Advanced (optional)*, ligue:
   - **Create recovery snapshots before edits**: cria um snapshot antes de cada alteração, para voltar atrás pelo painel *Instantâneos*.
   - **Automatically check for conflicting edits**: avisa se alguém mexeu na foto manualmente enquanto o agente trabalhava.
   - **Final visual review** (opcional): o agente confere o resultado final antes de devolver. É mais lento.

5. **Libere as pastas de exportação.** Por segurança, o servidor só exporta para pastas autorizadas, e o agente não consegue adicionar pastas sozinho. O arquivo `%APPDATA%\LightroomMCP\config.json` é criado na **primeira conexão** do Claude com o Lightroom. Depois disso, edite-o:
   ```json
   {
     "allowed_roots": [
       "C:\\Users\\<usuario>\\Pictures\\PPE"
     ]
   }
   ```
   Use barras invertidas duplas (`\\`). Para aplicar a mudança, rode:
   ```powershell
   npx -y @arc-photo/lightroom-mcp@1.3.1 restart
   ```

6. **Diagnóstico:**
   ```powershell
   npx -y @arc-photo/lightroom-mcp@1.3.1 doctor
   ```

**Alternativas** (também comunitárias, menos maduras ou sem suporte explícito ao Windows): [Automaat/lightroom-mcp](https://github.com/Automaat/lightroom-mcp), em que o plugin vai em `%APPDATA%\Adobe\Lightroom\Plugins\` e as operações de catálogo ainda estavam em desenvolvimento, e [yopiesuryadi/lightroom-classic-mcp-server](https://glama.ai/mcp/servers/yopiesuryadi/lightroom-classic-mcp-server), documentado para macOS.

### Passo 3B: Conector para Adobe Lightroom (nuvem)

O **Adobe Lightroom** (versão em nuvem, sem "Classic") **não** é suportado pelo MCP do passo 3A. As opções são:

- **Conector oficial "Adobe for Claude / Adobe for Creativity"**: conector remoto da Adobe, disponível no Claude Desktop e no claude.ai. Ative-o em *Configurações → Conectores* e faça login com a conta Adobe. Detalhes em <https://www.adobe.com/adobe-connectors/adobe-for-claude.html>.
- **Servidores comunitários para Lightroom em nuvem** (ex.: [`lr-mcp`](https://pypi.org/project/lr-mcp/)): exigem chaves próprias da API da Adobe.

> ⚠️ Nas duas opções, **as fotografias são enviadas aos serviços da Adobe**. Segundo relatos de terceiros, os recursos do conector oficial são mais limitados que os controles completos de revelação do Lightroom Classic. Verifique quais ferramentas aparecem para você antes de depender delas. Para RAWs locais e controle total, use o **passo 3A**.

### Passo 4: Verificar a instalação

1. Abra o Lightroom Classic com o catálogo.
2. **Claude Code:** rode `claude mcp list`. O `lightroom-mcp` deve aparecer como conectado. Dentro do `claude`, o comando `/mcp` mostra as ferramentas.
   **Claude Desktop:** em *Configurações → Desenvolvedor* (ou no menu de ferramentas da conversa), o `lightroom-mcp` deve aparecer ativo.
3. Peça ao Claude: *"Liste as fotos selecionadas no Lightroom."* Se ele responder com fotos do catálogo, a integração está funcionando.

---

## Como usar

### Com Claude Code

Na pasta do projeto:

```powershell
claude
```

E então:

```
Siga as instruções de @prompts/photo-editor.md. Analise as fotos selecionadas no Lightroom
Classic usando @references e @STYLE_PROFILE.md e me apresente o plano de edição.
Culto: Especial de Natal, ministro: Pr. João, data: 2026-12-24.
```

### Com Claude Desktop

Crie um **Projeto** no Claude Desktop e:

1. Cole o conteúdo de `prompts/photo-editor.md` nas **instruções do projeto**.
2. Adicione `STYLE_PROFILE.md` e as imagens de `references/` como **arquivos do projeto**.
3. Em cada conversa, informe data, ministro e culto, e peça a análise das fotos selecionadas no Lightroom.

### Fluxo recomendado

1. Importe os RAWs no Lightroom Classic (de preferência com a opção **Adicionar**, que mantém os arquivos no lugar).
2. Selecione um **lote de até 10 fotos**.
3. Peça a análise ao agente e revise o plano de edição.
4. Autorize. O agente aplica os ajustes e exporta.
5. Revise os resultados e, se necessário, peça correções em linguagem natural ("o rosto ficou muito claro", "quero um pouco mais de contraste").

**Sem MCP:** o agente funciona em *modo orientado*. Envie a foto (ou uma prévia) na conversa e ele devolve uma tabela de ajustes, painel por painel, para você aplicar manualmente no Lightroom.

---

## Perfil estético e referências

- `references/`: fotografias aprovadas que representam o padrão desejado. Para mudar o estilo, substitua ou acrescente referências.
- `STYLE_PROFILE.md`: descrição estruturada do estilo (exposição, cor, curva, luz, nitidez, ajustes sugeridos, regras de consistência e limitações).

O agente usa as referências como **parâmetros de avaliação**, não como um estilo a ser copiado cegamente.

---

## Regras de segurança dos arquivos

- O **RAW original nunca é modificado**: o Lightroom é não destrutivo e grava os ajustes no catálogo ou em XMP.
- Exportações ficam em pastas separadas (`editadas\`) e não sobrescrevem arquivos existentes sem confirmação.
- O agente **não edita sem autorização** e não considera uma edição concluída sem inspecionar o resultado.
- O agente não remove fotos do catálogo nem apaga arquivos.
- Fotografias só são enviadas a serviços externos (ex.: conector de nuvem) com aviso prévio.

Configurações de exportação padrão: **JPEG, qualidade ≥ 95, resolução máxima, sRGB, nome-base preservado**.

---

## Solução de problemas

| Sintoma | O que fazer |
|---|---|
| `npx` não encontrado | Instale o Node.js LTS, reabra o terminal e use a forma `cmd /c npx ...`. |
| MCP aparece desconectado | Verifique se o Lightroom Classic está **aberto** com um catálogo e rode `npx -y @arc-photo/lightroom-mcp@1.3.1 doctor`. |
| Plugin não aparece no Lightroom | *Arquivo → Gerenciador de plug-ins*: ative o **Lightroom MCP** e reinicie o Lightroom. |
| Exportação recusada | Inclua a pasta de destino em `%APPDATA%\LightroomMCP\config.json` e rode `... restart`. |
| Ferramentas não aparecem no Claude Desktop | Feche o Claude Desktop pela bandeja do sistema e abra de novo. Revise o JSON de configuração. |
| Recurso indisponível (ex.: AI Denoise) | Alguns recursos dependem da versão do Lightroom Classic (ex.: Denoise com IA exige a versão 15+). |

---

## Limitações conhecidas

- As integrações MCP do Lightroom são **comunitárias** (não oficiais da Adobe) e podem mudar entre versões.
- O MCP recomendado **não faz recorte, endireitamento nem Point Color**. Também não tem máscaras de pincel, objeto, paisagem, pessoas ou intervalo. Ele oferece apenas máscaras de sujeito, céu, fundo, radial e linear. O que faltar, o agente indica e você faz manualmente.
- **Redução de ruído com IA** exige Lightroom Classic 15+, e **Desfoque de lente**, 13.3+.
- O Lightroom em nuvem tem integração mais limitada e envia as fotos para a Adobe.
- O Lightroom Classic não roda no Linux. Para Linux, use o branch com LightCraft.
- O agente não recupera informações que não foram capturadas (foco perdido, altas-luzes estouradas, desfoque de movimento).
