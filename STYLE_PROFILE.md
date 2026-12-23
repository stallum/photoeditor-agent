# Professional Photo Editor — Style Profile

> **Status:** v0.1, rascunho para aprovação.
> **Base:** análise visual das 8 imagens em `references/` (`ref_01` a `ref_08`), em JPEG já editado e comprimido.
> Os valores de ajuste da seção 7 são **pontos de partida estimados** a partir dessas imagens, não medições. Toda foto deve ser avaliada individualmente.

---

## 1. General Aesthetic

Fotografia **documental de comunidade e eventos**: momentos espontâneos de conexão (sorrisos, conversas, abraços, oração, pregação), com acabamento **natural, quente na pele e contido nas cores**, próximo de um *look* fílmico moderno.

Traços que definem a identidade:

- **A pessoa é o assunto.** A pele quente e luminosa é a área mais atraente da imagem; o ambiente fica mais neutro, frio ou escuro.
- **Separação por profundidade.** Fundo desfocado, muitas vezes com um elemento desfocado em primeiro plano (ombro, cabeça, celular) emoldurando o sujeito.
- **Cor contida.** Saturação geral baixa a moderada, com no máximo uma cor de destaque por imagem.
- **Acabamento suave.** Pretos com densidade mas frequentemente levemente levantados (fosco); transição suave nos realces.
- **Emoção acima de técnica.** Leve movimento ou ruído é aceitável quando o momento é forte (ref_02).
- **Orientação vertical (2:3)** em todas as referências.

Não é um estilo de alto contraste "publicitário", HDR, nem de cores vibrantes.

## 2. Exposure and Tonality

- **Exposure:** exposição pelo rosto. A pele do sujeito principal deve ficar clara e luminosa, cerca de ⅔ a 1 ponto acima de um tom médio, sem estourar. O fundo pode ficar mais escuro (ref_01, ref_07) ou mais claro (ref_03, ref_06) conforme a cena, mas nunca compete com o rosto.
- **Highlights:** sempre recuperados o suficiente para manter textura em roupas brancas (ref_04, ref_08) e pele. Céus e janelas podem ficar claros e quase sem detalhe quando a cena é de contraluz (ref_03, ref_06), desde que a transição seja suave e sem bordas duras.
- **Shadows:** abertas o bastante para mostrar detalhe em cabelos e roupas escuras, sem achatar a imagem. Roupas pretas devem continuar lendo como pretas.
- **Whites:** limpos e claros; o ponto branco é próximo do máximo, mas sem clipping em áreas importantes.
- **Blacks:** densos. Dois acabamentos aparecem nas referências:
  - **Fosco** (ref_01, ref_03, ref_04, ref_07): preto levantado levemente pela curva; aparência de filme.
  - **Profundo** (ref_02, ref_05, ref_08): preto mais próximo do total, em cenas noturnas, de sol forte ou de palco.
  Escolha o acabamento pela luz da cena, não aleatoriamente (ver seção 9).

## 3. Color Science

- **Temperature:** pele **levemente quente** (dourada, pêssego), nunca amarelada ou alaranjada. Ambientes internos com luz incandescente são corrigidos até ficarem quentes porém críveis (ref_04); ambientes externos e com janela ficam neutros (ref_06).
- **Tint:** neutro. Corrigir dominantes verdes (fluorescentes, LED) e magentas. Na ref_03, um leve rosado/lavanda nas altas-luzes do céu é aceito como parte do contraluz.
- **Dominant colors:** tons de pele quentes; neutros (cinzas, brancos, paredes) neutros ou levemente frios (azul-acinzentado, verde-azulado); pretos neutros.
- **Saturation:** contida. Verdes e amarelos do ambiente são especialmente reduzidos. A pele mantém saturação natural, sem ficar laranja.
- **Color relationships:**
  - Contraste **quente × frio** sutil: pele quente contra ambiente frio/neutro (ref_01, ref_05, ref_07, ref_08). É um *teal & orange* muito discreto, nunca evidente.
  - **Uma cor de destaque** por imagem é permitida quando faz parte da cena: laranja da roupa (ref_05), azul da luz de palco (ref_08), azul-marinho do céu noturno (ref_02).
  - Luz colorida de palco ou ambiente é **preservada** no fundo, mas a pele é mantida o mais natural possível.

## 4. Contrast and Tone Curve

- **Contraste global:** médio. A separação vem mais da luz e da profundidade de campo do que de contraste forte.
- **Curva:** S suave.
  - Ponto preto levantado (≈ 5% a 8% na saída) para o acabamento fosco; sem levantar em cenas de preto profundo.
  - Meios-tons ligeiramente elevados para luminosidade da pele.
  - Topo levemente comprimido para transição suave dos realces.
- **Contraste local (Claridade/Textura):** baixo a moderado. Rostos com textura natural, sem efeito "duro"; nunca claridade alta em pele.

## 5. Lighting Characteristics

As referências cobrem quatro situações de luz; o estilo se adapta a cada uma:

| Situação | Referências | Característica | Tratamento |
|---|---|---|---|
| Luz de janela / interna suave | ref_01, ref_04, ref_07 | Luz lateral, fundo mais escuro ou com bokeh quente | Pele quente, fundo dessaturado, preto fosco |
| Contraluz / dia claro | ref_03, ref_06 | Fundo claro, altas-luzes quase brancas, ar leve | Exposição para o rosto, contraste baixo, preto levantado, cores suaves |
| Sol direto | ref_05 | Sombras duras, alto contraste natural | Recuperar realces na pele, manter sombras profundas, destaque de cor preservado |
| Noite / palco | ref_02, ref_08 | Fonte pontual ou colorida, fundo escuro ou saturado | Preto profundo, luz colorida preservada no ambiente, pele corrigida para natural |

Em todas: **a luz que já está no rosto é valorizada**, não substituída. A edição reforça a direção da luz existente (por máscaras sutis de rosto/sujeito), sem criar luz que não existia.

## 6. Detail and Sharpness

- **Foco:** o sujeito principal nítido, principalmente olhos; o resto pode estar desfocado.
- **Nitidez:** moderada e mascarada (aplicada nas bordas, não na pele e nem no fundo liso).
- **Ruído:** aceito como granulação leve e uniforme. Em ISO alto, reduzir ruído de luminância até ficar fino, sem plastificar pele. Ruído de cor sempre removido.
- **Granulação:** opcional e leve, para unificar o acabamento fílmico; nunca visível como efeito em si.
- **Pele:** textura preservada. Sem suavização de pele.

## 7. Lightroom / Lightroom Classic Adjustments

Parâmetros sugeridos para reproduzir o estilo (nomes dos controles do Lightroom Classic e do Lightroom).

> Valores de partida para RAW, perfil **Adobe Color** (ou *Adobe Portrait* em cenas com muitas peles), processo atual. São faixas, não um preset: ajuste cada foto pela análise e confira o resultado.

### Básico

| Controle | Faixa sugerida | Observação |
|---|---|---|
| Temperatura / Tonalidade | Por foto | Neutralizar a cena; depois aquecer levemente a pele (+100 a +300 K sobre o neutro). Tonalidade corrigindo verde/magenta. |
| Exposição | Por foto | Exposição pelo rosto. |
| Contraste | −10 a +10 | Contraste vem da curva e da luz. |
| Realces | −30 a −70 | Mais negativo em contraluz e sol forte. |
| Sombras | +15 a +40 | Sem achatar. |
| Brancos | +5 a +20 | Conferir clipping. |
| Pretos | −5 a −20 | Densidade; o "fosco" vem da curva. |
| Textura | −5 a +10 | Negativo apenas se a pele pedir. |
| Claridade | −5 a +10 | Nunca alto em rostos. |
| Remoção de névoa | −10 a +5 | Negativo só em contraluz leve (ref_03). |
| Vibratilidade | +5 a +15 | |
| Saturação | −5 a −20 | Cor contida. |

### Curva de tons

- Curva paramétrica/pontos: S suave.
- **Acabamento fosco:** ponto preto de (0,0) para cerca de (0, 15–20) em escala 0–255.
- **Preto profundo:** manter ponto preto em 0; S levemente mais forte.

### Mistura de cores (HSL)

| Cor | Matiz | Saturação | Luminância |
|---|---|---|---|
| Vermelho | 0 | −5 a −10 | 0 |
| Laranja (pele) | 0 a +5 | −5 a −15 | +5 a +15 |
| Amarelo | −5 a −15 | −15 a −35 | 0 |
| Verde | +10 a +30 | −30 a −60 | −10 a −20 |
| Água | 0 | −10 a −20 | 0 |
| Azul | −5 a −15 | −5 a −20 | −5 a −10 |
| Roxo / Magenta | 0 | −10 a −30 | 0 |

Exceção: a cor de destaque de cada cena (ex.: laranja da roupa em ref_05, azul do palco em ref_08) pode ter a saturação mantida.

### Gradação de cores

| Faixa | Matiz | Saturação |
|---|---|---|
| Sombras | 190–215 (azul-esverdeado) | 4–10 |
| Meios-tons | 0 | 0 |
| Realces | 35–50 (âmbar) | 4–10 |
| Mistura / Equilíbrio | 50 / 0 a +10 | |

### Calibração

- Primária azul: saturação +5 a +20 (pele mais limpa e cores mais ricas sem aumentar saturação global).
- Primária vermelha: matiz 0 a +5 quando a pele estiver avermelhada.

### Detalhe

| Controle | Faixa |
|---|---|
| Nitidez: Quantidade | 30–50 |
| Nitidez: Raio | 0,8–1,0 |
| Nitidez: Detalhe | 15–25 |
| Nitidez: Mascaramento | 40–70 |
| Redução de ruído: Luminância | Pelo ISO (0–30); usar Redução de ruído com IA em ISO alto, se disponível |
| Redução de ruído: Cor | 25 (padrão) |

### Efeitos

- Vinheta pós-corte: −5 a −15, só para conduzir o olhar.
- Granulação: quantidade 5–15, tamanho 20–25, rugosidade 50 (opcional).

### Óptica e geometria

- Ativar correção de perfil da lente e remoção de aberração cromática.
- Corte preferencial 2:3 vertical, quando a composição permitir; endireitar horizontes e verticais evidentes. (Se a integração MCP não oferecer recorte, indicar como ajuste manual.)

### Máscaras (quando disponíveis)

- **Sujeito/pessoa:** +0,1 a +0,3 de exposição e leve aquecimento, para destacar do fundo.
- **Fundo:** −0,1 a −0,3 de exposição e saturação reduzida, se competir com o sujeito.
- **Céu:** recuperar realces apenas o necessário para ter tom, sem deixar o céu escuro.

## 8. Reference Analysis

Análise individual das oito imagens em `references/`.

| Ref. | Cena | Luz | Cor | Tonalidade / acabamento | O que levar para o estilo |
|---|---|---|---|---|---|
| **ref_01** | Mulher de óculos sorrindo, interna; pessoa desfocada ao fundo, celular em primeiro plano | Janela lateral suave, fundo mais escuro | Pele quente e luminosa; paredes cinza-frias; cores muito contidas | Pretos levantados (fosco), contraste médio | Pele como ponto mais claro; ambiente dessaturado; moldura em primeiro plano |
| **ref_02** | Grupo em abraço, de costas, à noite, ao ar livre | Iluminação pública pontual; céu escuro | Céu azul-marinho; pele quente; preto das roupas profundo | Preto profundo, leve ruído/movimento | Emoção acima da técnica; preto denso em cenas noturnas; azul do céu como cor de destaque |
| **ref_03** | Grupo orando com as mãos nos ombros | Contraluz forte, céu claro | Céu quase branco com leve lavanda; pele quente; cores lavadas | Contraste baixo, pretos bem levantados, aparência fílmica | Contraluz claro e suave; não forçar detalhe no céu |
| **ref_04** | Mulher sorrindo em evento interno, luzes de varal ao fundo | Interna quente, bokeh de luzes | Tons creme e âmbar; pele quente; azul-escuro no primeiro plano | Suave, realces cremosos, preto levemente levantado | Calor controlado em luz incandescente; branco da roupa com textura |
| **ref_05** | Encontro à porta, mulher de laranja sorrindo | Sol direto, sombras duras | Parede cinza-azulada; laranja saturado como destaque | Contraste alto natural, preto profundo | Uma cor de destaque permitida; sombras duras mantidas |
| **ref_06** | Conversa em saguão com parede de vidro | Dia claro, luz difusa | Neutro a levemente frio; azuis claros; baixa saturação | Claro e arejado, contraste baixo | Ambiente high-key limpo, sem dominantes |
| **ref_07** | Duas mulheres acenando em evento interno | Interna, luz mista | Pele quente; fundo verde-azulado acinzentado; reflexos quentes no cabelo | Preto levantado, fosco, desfoque forte | Contraste quente × frio sutil; profundidade de campo rasa |
| **ref_08** | Pregador com Bíblia e microfone no palco | Luz de palco, fundo azul-ciano | Azul-ciano dominante no fundo; camiseta branca levemente azulada; pele quente-neutra | Preto profundo nas silhuetas de primeiro plano | Preservar a luz de palco no fundo, manter a pele natural; silhuetas como moldura |

> O `references/ref_09.jpg` existe apenas no branch `first-execute` e ainda não foi analisado aqui.

## 9. Consistency Rules

Características que devem ser preservadas em todo o lote:

1. **Pele natural e levemente quente** em todas as fotos, mesmo com luz colorida no ambiente.
2. **Sujeito mais claro e mais quente que o fundo.**
3. **Saturação contida**; no máximo uma cor de destaque, e só se já existir na cena.
4. **Acabamento definido pela luz da cena:**
   - interna suave, contraluz, dia claro → **preto fosco**;
   - noite, palco, sol direto → **preto profundo**.
   Fotos da mesma situação, no mesmo evento, devem ter o mesmo acabamento.
5. **Contraste médio** e transição suave nos realces.
6. **Textura de pele preservada;** sem suavização e sem claridade alta em rostos.
7. **Balanço de branco consistente** entre fotos da mesma cena e do mesmo horário.
8. **Nenhum efeito evidente:** vinheta, granulação e gradação de cores devem ser percebidos só como acabamento.
9. **Identidade preservada:** cor de pele, cabelo e roupas reconhecíveis; não alterar traços.

## 10. Limitations

Características que não podem ser reproduzidas apenas por ajustes de edição:

- **Profundidade de campo rasa** e bokeh (ref_01, ref_04, ref_07): dependem de abertura, lente e distância. A edição só reforça levemente com máscaras; não simula desfoque convincente.
- **Primeiro plano desfocado** emoldurando o sujeito: decisão de composição no momento da captura.
- **Direção e suavidade da luz** (janela lateral em ref_01, contraluz em ref_03, sol duro em ref_05): a edição valoriza a luz existente, mas não cria uma nova direção de luz.
- **Cor da luz de palco** (ref_08): depende da iluminação do evento.
- **Expressão e momento** (sorrisos, abraços, oração): dependem do fotógrafo.
- **Foco perdido, desfoque de movimento** e **realces totalmente estourados** no RAW não são recuperáveis.
- **Orientação vertical 2:3:** uma foto horizontal só pode ser cortada se houver resolução e composição suficientes.
- **Referências em JPEG comprimido:** os valores da seção 7 são estimativas visuais, não parâmetros extraídos das edições originais.
