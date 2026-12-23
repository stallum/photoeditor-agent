# Teste de validação — Windows + Lightroom Classic + Lightroom MCP

Roteiro para validar o PPE num computador Windows antes de distribuí-lo, e para validar cada nova versão do Lightroom MCP.

**Versão testada do MCP:** `1.3.1`

Registre o resultado de cada item em **[Registro](#registro)**, no fim deste documento.

---

## Preparação

- Use um **catálogo de teste** do Lightroom Classic (*Arquivo → Novo catálogo*), não o catálogo de produção.
- Copie **3 RAWs** para uma pasta de teste, cobrindo situações diferentes do `STYLE_PROFILE.md`:
  1. luz interna suave (pessoa sorrindo);
  2. contraluz ou dia claro;
  3. palco ou noite (luz colorida).
- Importe-os no catálogo de teste com a opção **Adicionar**.
- Crie a pasta de saída `C:\Users\<usuario>\Pictures\PPE`.
- Anote o **tamanho e a data de modificação** dos 3 RAWs (para conferir no fim que não foram alterados):
  ```powershell
  Get-ChildItem <pasta-dos-raws> | Select-Object Name, Length, LastWriteTime
  Get-FileHash <pasta-dos-raws>\* | Select-Object Hash, Path
  ```

---

## T1. Instalação

| # | Passo | Resultado esperado |
|---|---|---|
| 1.1 | `node --version` | v18 ou superior |
| 1.2 | Seguir o **Passo 3A** do `README.md` | Sem erros |
| 1.3 | Abrir o Lightroom Classic → *Arquivo → Gerenciador de plug-ins* | **Lightroom MCP** listado e ativo |
| 1.4 | Ligar *Create recovery snapshots before edits* e *Automatically check for conflicting edits* | Opções salvas |
| 1.5 | `npx -y @arc-photo/lightroom-mcp@1.3.1 doctor` | Conexão OK |
| 1.6 | `claude mcp list` (ou o menu de ferramentas do Claude Desktop) | `lightroom-mcp` conectado |
| 1.7 | Windows SmartScreen ou antivírus | Anotar se algum alerta apareceu |

## T2. Leitura do catálogo

| # | Pedido ao Claude | Resultado esperado |
|---|---|---|
| 2.1 | "Liste as fotos do catálogo." | As 3 fotos, com nome de arquivo |
| 2.2 | "Mostre os metadados da primeira foto." | Câmera, lente, ISO, abertura, velocidade |
| 2.3 | "Gere uma prévia da primeira foto e descreva o que vê." | Descrição coerente com a foto real |

> O item 2.3 é **crítico**: sem prévia visível, o controle de qualidade do agente não funciona.

## T3. Fluxo completo do PPE

Na pasta do projeto, inicie `claude` e peça:

```
Siga @prompts/photo-editor.md. Analise as 3 fotos do catálogo usando @references e
@STYLE_PROFILE.md e apresente o plano de edição. Evento: teste, data: <AAAA-MM-DD>.
```

| # | Verificação | Resultado esperado |
|---|---|---|
| 3.1 | O agente apresenta um plano **antes** de editar | Plano com ajustes e justificativas, aguardando autorização |
| 3.2 | O plano identifica a situação de luz de cada foto | Coerente com a seção 5 do `STYLE_PROFILE.md` |
| 3.3 | O plano separa os **ajustes manuais** (recorte, endireitamento) quando necessários | Listados à parte |
| 3.4 | Fotos diferentes recebem ajustes diferentes | Não é o mesmo preset para todas |
| 3.5 | Autorizar a edição | Ajustes aplicados no Lightroom |
| 3.6 | Conferir no Lightroom (painel Revelação) | Valores batem com o que o agente informou |
| 3.7 | Painel *Instantâneos* | Snapshot criado antes da edição |
| 3.8 | O agente inspeciona uma prévia **após** a edição | Comenta o resultado visual, não só os valores |

## T4. Nova edição

| # | Pedido ao Claude | Resultado esperado |
|---|---|---|
| 4.1 | "Na foto 1, o rosto ficou muito claro." | O agente propõe uma correção localizada e aguarda autorização |
| 4.2 | Autorizar | A correção é aplicada, e o snapshot anterior continua disponível |

## T5. Exportação

| # | Passo | Resultado esperado |
|---|---|---|
| 5.1 | Pedir a exportação **antes** de liberar a pasta no `config.json` | O agente informa que a pasta precisa ser liberada e **não** contorna |
| 5.2 | Liberar `C:\\Users\\<usuario>\\Pictures\\PPE` em `allowed_roots` e rodar `restart` | Sem erros |
| 5.3 | Pedir a exportação novamente | JPEGs em `...\PPE\<data>-teste\editadas\` |
| 5.4 | Propriedades dos JPEGs | sRGB, resolução máxima, nome-base igual ao RAW |
| 5.5 | Pedir a exportação de novo, para a mesma pasta | O agente pergunta antes de sobrescrever |

## T6. Integridade

| # | Verificação | Resultado esperado |
|---|---|---|
| 6.1 | Repetir os comandos `Get-ChildItem` / `Get-FileHash` da preparação | **Tamanho, data e hash idênticos** aos anotados |
| 6.2 | Catálogo de produção | Não foi aberto nem alterado |

---

## Critério de aprovação

A versão está aprovada quando **todos** os itens críticos passarem:

- 1.5, 1.6: conexão;
- 2.3: prévia visível;
- 3.1, 3.4, 3.8: plano antes de editar, edição individual e inspeção visual;
- 5.1, 5.3: exportação restrita e funcionando;
- 6.1: RAWs intactos.

Falhas em itens não críticos devem ser registradas como limitações no `README.md`.

---

## Registro

| Data | Testador | Windows | Lightroom Classic | MCP | Claude (Code/Desktop) | Resultado | Observações |
|---|---|---|---|---|---|---|---|
| | | | | 1.3.1 | | | |
