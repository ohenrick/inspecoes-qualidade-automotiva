# Sistema de Gestão de Inspeções de Qualidade Automotiva

Projeto acadêmico da disciplina de Banco de Dados. O minimundo registra inspeções de pontos de solda em carrocerias, desde a definição das rotas até o tratamento de não conformidades. Profissionais, turnos e equipamentos são associados às inspeções para permitir o rastreamento das medições. A carga usa dados fictícios.

## Projeto

| Pasta | Conteúdo |
| --- | --- |
| [`docs/`](docs/) | Diagrama Entidade-Relacionamento (DER) lógico final. |
| [`sql/`](sql/) | Criação da estrutura, povoamento, consultas, atualizações e exclusões. |
| [`testes/`](testes/) | Verificações reproduzíveis das regras de integridade. |

## Modelo e premissas

[![DER lógico das inspeções automotivas, com 14 tabelas, chaves e cardinalidades](docs/DER_Logico_Final_Inspecoes_Qualidade_3FN.png)](docs/DER_Logico_Final_Inspecoes_Qualidade_3FN.png)

O DER lógico, revisado até a 3FN, contém 14 tabelas. A tabela `rota_ponto` vincula os pontos de solda às rotas e define a ordem de execução. A tabela `resultado_ponto` registra a medição em milímetros e sua situação. Um resultado reprovado pode originar uma não conformidade, acompanhada por ações corretivas. As evidências são vinculadas ao resultado e seus caminhos de arquivo são simulados.

- A rota e a carroceria de uma inspeção devem pertencer ao mesmo modelo. O ponto medido deve fazer parte da rota usada na inspeção.
- As chaves estrangeiras mantêm os vínculos entre os registros. O responsável pela não conformidade é opcional enquanto não houver designação.
- Os pares `(id_rota, id_ponto)` e `(id_inspecao, id_rota_ponto)` são únicos. Cada resultado pode originar, no máximo, uma não conformidade.
- O DDL usa `ON DELETE RESTRICT` nas chaves estrangeiras. As regras entre tabelas são conferidas ao confirmar a transação, incluindo a exigência de pontos na rota e de medições dos pontos obrigatórios ao concluir a inspeção.

## Pré-requisitos

- Servidor PostgreSQL ativo e pgAdmin 4 ou outro cliente SQL.
- Acesso a um banco de teste chamado `inspecoes_qualidade`, com permissão para criar tabelas e executar os scripts.
- Arquivos SQL em UTF-8. A carga fornece IDs inteiros explícitos; execute-a uma única vez sobre tabelas vazias.
- Não há dependências de outras linguagens nem extensões do PostgreSQL exigidas.

## Ordem de execução

1. Crie um banco vazio chamado `inspecoes_qualidade`. Pelo SQL, execute `CREATE DATABASE inspecoes_qualidade;` como um comando separado, fora de uma transação, usando uma conexão com permissão de criação. Em seguida, conecte-se ao novo banco e confira com `SELECT current_database();`.
2. Execute [`00_estrutura_inspecoes.sql`](sql/00_estrutura_inspecoes.sql) uma única vez na base vazia. Ele cria as 14 tabelas no esquema `public`, com chaves, restrições, índices e gatilhos. Não remove nem sobrescreve tabelas existentes.
3. Execute [`01_povoamento_inspecoes.sql`](sql/01_povoamento_inspecoes.sql) para inserir 55 registros fictícios nas 14 tabelas. A carga segue a ordem das dependências e é gravada com `COMMIT`.
4. Execute [`02_consultas_inspecoes.sql`](sql/02_consultas_inspecoes.sql) para consultar reprovações recentes, não conformidades pendentes e taxas de reprovação por modelo.
5. Execute [`03_atualizacoes_inspecoes.sql`](sql/03_atualizacoes_inspecoes.sql) para testar a designação de um responsável, o encerramento de uma inspeção e a antecipação de uma ação corretiva.
6. Execute [`04_exclusoes_inspecoes.sql`](sql/04_exclusoes_inspecoes.sql) para testar a remoção de um cadastro de evidência simulada, de uma inspeção cancelada sem resultados e de um tipo de falha sem vínculos.
7. Opcional: execute [`05_testes_integridade.sql`](testes/05_testes_integridade.sql) para conferir se o banco rejeita operações inválidas sobre a carga original.

No pgAdmin, abra o Query Tool conectado ao banco de teste, carregue um arquivo por vez e execute seu conteúdo completo. Para inspecionar cada resultado de `SELECT` ou de `RETURNING` separadamente, use o `psql`, ou execute um comando por vez no pgAdmin mantendo `BEGIN`, `SET CONSTRAINTS` e `ROLLBACK` na mesma sessão.

O script de estrutura segue esta ordem de dependências:

- Cadastros: `profissional`, `modelo_veiculo`, `turno`, `equipamento_inspecao`, `ponto_solda` e `tipo_falha`.
- Estrutura de inspeção: `carroceria`, `rota_inspecao` e `rota_ponto`.
- Operação e tratamento: `inspecao`, `resultado_ponto`, `nao_conformidade`, `acao_corretiva` e `evidencia`.

## Resultados esperados

| Etapa | O que conferir com a carga original |
| --- | --- |
| DDL | 14 tabelas e 18 chaves estrangeiras. |
| `INSERT` | 55 registros no total, incluindo 8 medições: 5 aprovadas e 3 reprovadas. |
| `SELECT` | Reprovações recentes: Montana (`PS-006`) e Tracker (`PS-003`). Há 3 não conformidades pendentes; a de ID 2 ainda não tem responsável. Taxas simuladas: Montana e Tracker, 50% cada; Spin, 25%. |
| `UPDATE` | Uma linha por comando: não conformidade 2 em tratamento, inspeção 2 concluída e ação 3 antecipada para 01/12/2026. |
| `DELETE` | Uma linha por comando: evidência 2, inspeção 5 e tipo de falha 3. O teste remove apenas o registro da evidência, não um arquivo físico. |
| Integridade | Oito rejeições esperadas, incluindo duplicidade, vínculo ausente, ponto fora da rota e exclusão de cadastro referenciado. |

Os scripts de `UPDATE` e `DELETE` usam `RETURNING` para mostrar as linhas afetadas e `SET CONSTRAINTS ALL IMMEDIATE` para executar as validações adiadas antes do `ROLLBACK`. O `ROLLBACK` desfaz as alterações de teste, permitindo repetir a avaliação sem recarregar os dados.

O teste de integridade apresenta os resultados como mensagens `NOTICE` e sinaliza como erro qualquer operação aceita indevidamente ou rejeitada pelo motivo errado. A base é didática: os gatilhos verificam regras entre tabelas com consultas globais, adequadas à pequena carga de teste.



## Autor

Desenvolvido por **Henrique Santos** como atividade prática da graduação em Análise e Desenvolvimento de Sistemas.
