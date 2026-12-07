# SOC distribuído com Zeek, Wazuh, TheHive e Cortex

**Autor:** kaua

**Disciplina:** [preencher]

**Data:** dezembro de 2026

## 1. Introdução

Uma operação de segurança precisa de um lugar único para ver o que aconteceu, decidir se aquilo é um incidente e guardar a trilha do que foi feito. O NIST descreve a resposta a incidentes como um ciclo de preparação, detecção e análise, contenção, erradicação e recuperação, seguido de lições aprendidas (NIST, 2012). Um SOC é a equipe e o conjunto de sistemas que executam esse ciclo no dia a dia.

O problema deste trabalho é montar esse ciclo com quatro ferramentas abertas, cada uma num dispositivo próprio, ainda que virtualizado:

1. O Zeek observa pacotes e produz logs de conexão, SSH, DNS, HTTP, SSL e arquivos.
2. O Wazuh recebe esses logs no agente, aplica regras no manager e gera um alerta quando o limiar é atingido.
3. O TheHive recebe o alerta, guarda o caso e extrai observáveis (IPs, e o que mais a integração conseguir ler).
4. O Cortex analisa um observável e devolve um relatório ao caso.

A implantação deste repositório usa Docker para representar os quatro dispositivos numa máquina com 16 GB de RAM. A tabela de equivalência está no README. As senhas são de laboratório.

## 2. Implementação

### 2.1 Visão da rede

```
+------------------+     logs JSON      +----------------------+
| Nó Zeek          | -----------------> | Nó Wazuh             |
| zeek + ssh alvo  |    agente 1514     | manager, indexer,    |
| porta 2222       |                    | dashboard, agente    |
+------------------+                    +----------+-----------+
                                                   | alerta HTTP
                                                   v
+------------------+     job do analyzer +----------------------+
| Nó Cortex        | <-----------------> | Nó TheHive           |
| cortex :9001     |     relatório       | thehive :9000        |
| analyzer local   |                     | Cassandra            |
+------------------+                     +----------------------+
         \__________________________________________/
                    Elasticsearch 7 (índices separados)
```

O tráfego de teste entra pela interface `eth0` do contêiner Zeek. O Zeek só registra o que essa interface entrega (Zeek Project, 2026). O alvo SSH usa a mesma pilha de rede (`network_mode: service:zeek`), porque no Docker Desktop um contêiner não enxerga a rede física do Windows. O estudo de caso foi desenhado em cima desse limite.

### 2.2 Estruturas de dados

Há quatro registros no caminho. Cada um é a saída de um nó e a entrada do próximo.

**Log do Zeek (ssh.log, uma linha JSON).** Campos usados pelas regras:

| Campo | Papel |
| --- | --- |
| ts | instante do evento |
| uid | identificador da conexão, liga ssh.log ao conn.log |
| id.orig_h / id.orig_p | IP e porta de quem iniciou |
| id.resp_h / id.resp_p | IP e porta do destino |
| auth_success | verdadeiro ou falso |
| client / server | banners SSH |

Os outros arquivos (`conn.log`, `dns.log`, `http.log`, `ssl.log`, `files.log`) seguem o mesmo estilo. `files.log` passa a ter hashes quando o script carrega `base/files/hash`. A política está em `config/zeek/capture.zeek`.

**Alerta do Wazuh.** O manager grava um JSON com `rule` (id, level, description), `agent` (id, name, ip), `data` (campos do log, mais a etiqueta `zeek.log`) e `full_log`. A amostra versionada é `testes/alerta-ssh.json`.

**Alerta do TheHive 5.** Corpo de `POST /api/v1/alert`:

| Campo | Origem |
| --- | --- |
| type, source | fixos: `wazuh` e `Wazuh` |
| sourceRef | `wazuh-` mais o id do alerta, para o TheHive recusar duplicata |
| title | id e descrição da regra |
| description | regra, agente, IP de origem e um trecho do log |
| severity | 1 a 4, tabela abaixo |
| observables | um item `ip` por endereço encontrado |
| tags | id da regra e `soc-lab` |

**Relatório do Cortex.** O analyzer `LocalIpContext` devolve `ip`, `versao`, `escopo` (`loopback`, `privado`, `publico` ou `especial`), flags booleanas e um comentário curto. O TheHive mostra isso no observável.

Tabela de severidade em `severidade()` (`config/wazuh/integrations/custom-thehive.py`): nível Wazuh até 6 vira 1; de 7 a 9 vira 2; de 10 a 12 vira 3; de 13 em diante vira 4. A regra do estudo de caso é nível 10, portanto severidade 3 (alta).

### 2.3 Zeek

O contêiner `zeek/zeek:7.2.0` sobe com `NET_ADMIN` e `NET_RAW` e executa `zeek -i eth0 -C /site/capture.zeek`. A flag `-C` ignora checksums que o proxy do Docker costuma quebrar. `json-logs.zeek` e `LogAscii::use_json` fazem uma linha JSON por evento. Os arquivos nascem em `/logs/current` no volume `zeek_logs`. Esse formato é o que o `localfile` do Wazuh com `log_format` json consome (Wazuh, 2026c).

O serviço `alvo-ssh` (`lscr.io/linuxserver/openssh-server`) escuta na porta 2222 dessa mesma pilha. Usuário `lab`, senha `lab-correta`, autenticação por senha ligada. Publicar a porta no serviço Zeek deixa o host Windows alcançar `localhost:2222` e, ao mesmo tempo, outro contêiner alcançar `zeek:2222`.

### 2.4 Wazuh

A base é o single-node 4.12.0 do projeto wazuh-docker (Wazuh, 2026b): indexer OpenSearch, manager e dashboard. Os YAML e o `ossec.conf` de partida vêm dessa versão; o certificado é gerado por `config/wazuh/generate-indexer-certs.yml` na primeira subida. O dashboard fica em `https://localhost:8443` (porta 5601 do contêiner). Usuário `admin`, senha de demonstração `SecretPassword`.

A leitura dos logs JSON do Zeek por um agente é o arranjo que a Wazuh descreve para monitoramento de rede (Wazuh, 2025). O agente `wazuh/wazuh-agent:4.12.0` chama-se `sensor-zeek`, aponta para `wazuh.manager:1514` e lê os JSON em `/var/log/zeek/current/`. Cada `localfile` em `config/wazuh/agent/ossec.conf` usa `log_format` json e uma etiqueta `zeek.log` com o nome do arquivo (`ssh`, `conn`, `dns`, `http`, `ssl`, `files`). Sem essa etiqueta as regras não saberiam qual arquivo produziu o JSON.

As regras locais ficam em `config/wazuh/rules/local_rules.xml`:

| Regra | Nível | Função |
| --- | --- | --- |
| 100100 | 0 | agrupa qualquer evento com a etiqueta Zeek; não vira alerta |
| 100200 | 5 | `zeek.log` é `ssh` e `auth_success` é falso |
| 100201 | 10 | a 100200 ocorreu 6 vezes em 120 segundos com o mesmo `id.orig_h` |

A 100201 cita a técnica T1110 do MITRE ATT&CK, força bruta (MITRE, 2026). O limiar de seis tentativas é uma decisão deste laboratório: uma falha isolada continua visível no Wazuh (regra 100200) e não abre caso no TheHive. A integração em `ossec.conf` envia somente a regra 100201.

O integratord do Wazuh não chama o `.py` direto. Ele executa `custom-thehive`, um shell no mesmo formato das integrações oficiais, e esse shell chama `custom-thehive.py` com o Python do manager. Argumentos: arquivo do alerta, chave, URL (`http://thehive:9000`) e timeout. A chave não fica no XML. O XML manda o marcador `arquivo`, e `ler_chave()` lê `/var/ossec/integrations/thehive.key`, copiado na subida por `config/wazuh/99-soc`.

Funções do script:

- `severidade` traduz o nível numérico.
- `coletar_ips` junta `data.srcip`, `data.id.orig_h`, `data.id.resp_h` e `agent.ip`, sem repetir e sem o valor `any`.
- `montar` produz o dicionário do TheHive.
- `enviar` faz o POST com `Authorization: Bearer` e trata HTTP 400 de `sourceRef` duplicado como sucesso idempotente.

Na inicialização do manager, `entrypoint.sh` instala `99-soc` em `/etc/cont-init.d/` para a cópia ocorrer depois do init da imagem, que recria arquivos em volumes vazios.

### 2.5 TheHive

Imagem `strangebee/thehive:5.2`, porta 9000. A configuração `config/thehive/application.conf` liga o JanusGraph ao Cassandra 4.1 (`cluster-name` `thp`, keyspace `thehive`) e o índice ao Elasticsearch 7.17.9 (índice `thehive`), no desenho descrito pela StrangeBee (StrangeBee, 2026). Arquivos de caso ficam no volume local `thehive_files`. O módulo Cortex é carregado na subida; o servidor do Cortex em si é cadastrado na interface, com a URL `http://cortex:9001` e uma API key.

O primeiro boot cria `admin@thehive.local` e imprime a senha no log. A API key desse usuário é o que o Wazuh usa. Gravá-la é o passo `scripts/aplicar-chave-thehive.ps1`, que escreve `config/wazuh/integrations/thehive.key` e reinicia o manager.

### 2.6 Cortex

Imagem `thehiveproject/cortex:3.1.7`, porta 9001, mesmo Elasticsearch, índice `cortex` (StrangeBee, 2026b). O arquivo `config/cortex/application.conf` aponta a busca para `http://elasticsearch:9200`, liga autenticação local e define o runner de jobs como Docker no socket `/var/run/docker.sock`.

VirusTotal, AbuseIPDB, MISP e Shodan ficam de fora desta entrega porque cada um exige conta e chave. O analyzer que fecha o fluxo sem rede externa é o `LocalIpContext`. A definição JSON está em `config/cortex/analyzers/LocalIpContext/LocalIpContext.json` (`dataTypeList`: `ip`, versão `1.0`). A imagem construída pelo laboratório chama-se `cortexneurons/localipcontext:1.0`, que é o nome que o runner do Cortex procura a partir do nome do analyzer em minúsculas e da versão.

`LocalIpContext.run` lê o observável com `get_data()`, interpreta com `ipaddress` e classifica o escopo. `summary` publica uma taxonomia `escopo` para a lista de jobs do Cortex. Um IP inválido termina em `self.error`.

Para um IP público o comentário do relatório diz que vale cruzar com reputação externa, se no futuro existir chave. O código não chama essas APIs.

### 2.7 Entrada, saída e decisões que o enunciado não fixou

| Etapa | Entrada | Saída |
| --- | --- | --- |
| Zeek | quadros em eth0 | linhas JSON em `/logs/current/*.log` |
| Agente | essas linhas | evento JSON com etiqueta `zeek.log` |
| Manager | evento | alerta se a regra 100200 ou 100201 casa |
| Integração | alerta da 100201 | `POST /api/v1/alert` |
| Analista / TheHive | observável IP | job no Cortex |
| Cortex | IP | JSON com `escopo` e taxonomia |

Decisões:

- Quatro papéis lógicos; banco e índice acompanham a aplicação que os usa.
- Elasticsearch 7 sem autenticação, compartilhado, com heap de 512 MB. O perfil oficial atual da StrangeBee reserva bem mais memória e não cabe com folga ao lado do Wazuh num host de 16 GB. Isso é aceitável só em laboratório isolado.
- Heap do Cassandra em 512 MB e do indexer do Wazuh em 1 GB, como no compose de referência da Wazuh.
- Porta do SSH em 2222, a padrão da imagem linuxserver. A regra não filtra porta: filtra o log SSH e `auth_success`.
- Só a regra 100201 abre caso. O enunciado fala em alerta de comportamento suspeito; uma única falha de senha não foi tratada como incidente.
- Analyzer local no lugar de VirusTotal, pelo critério de não depender de conta externa. O ponto de extensão é outro analyzer no mesmo catálogo, quando houver chave.
- O estudo de caso gera falha de login só contra o alvo Docker deste projeto.

### 2.8 Estudo de caso

Cenário: várias tentativas de autenticação SSH com senha incorreta contra o servidor de laboratório, no intervalo de dois minutos, a partir de um mesmo IP. No ATT&CK isso se aproxima de T1110 (MITRE, 2026). O gerador é `scripts/simular-falhas-ssh.sh`: oito conexões, senha `senha-errada`, destino `lab@zeek` porta 2222, dentro da rede `soc-lab`.

O que cada ferramenta deve mostrar:

1. Zeek: linhas em `ssh.log` com `auth_success` falso e o mesmo `id.orig_h`.
2. Wazuh: alertas da 100200 e, ao passar de seis, um alerta da 100201 no dashboard.
3. TheHive: um alerta cujo título começa com `[Wazuh 100201]`, severidade alta, observáveis IP.
4. Cortex: job `LocalIpContext` sobre o IP de origem. No Docker esse endereço é privado (rede da bridge). O comentário do relatório pede para não classificar isso, sozinho, como atacante externo.
5. Decisão do analista neste caso: registrar o evento como teste interno do laboratório, manter o caso para a apresentação e não aplicar contenção fora da rede Docker. Se o mesmo padrão aparecesse num endpoint real, os passos seguintes seriam desabilitar a conta visada, isolar o host na política de acesso e só então erradicar a causa (credencial fraca ou processo que insiste na senha) e recuperar o serviço (NIST, 2012). Este texto não descreve como produzir o ataque fora do laboratório.

## 3. Testes

### 3.1 Mapeamento Wazuh para TheHive

Comando, na raiz do projeto: `python scripts/testar-mapeamento.py`.

Entrada: `testes/alerta-ssh.json` (regra 100201, nível 10, IPs 172.28.0.8, 172.28.0.3 e 172.28.0.4).

Resultado obtido em 7 de dezembro de 2026, sem Docker, só com o Python local. O programa terminou com `OK` e o corpo abaixo (campos principais):

- `sourceRef`: `wazuh-1700000000.100201`
- `severity`: 3
- `observables`: os três IPs, `dataType` `ip`
- título: `[Wazuh 100201] Varias autenticacoes SSH sem sucesso a partir do mesmo IP (Zeek).`

A função `severidade` também foi conferida nos níveis 6, 8 e 15 (saídas 1, 2 e 4).

### 3.2 Roteiro na stack, para preencher depois da subida

O Docker não estava instalado na máquina em que o repositório foi preparado, então os testes de contêiner ainda não têm resultado obtido. Cada linha deve ser preenchida com o que aparecer na apresentação (print ou trecho de log).

| Teste | Procedimento | Resultado esperado | Resultado obtido |
| --- | --- | --- | --- |
| Certificados e compose | `.\scripts\subir.ps1` | serviços em execução | |
| TheHive e Cortex | abrir as portas 9000 e 9001 e ler a senha no log | tela de login | |
| Log do Zeek | `docker compose exec zeek ls /logs/current` depois do script de SSH | `ssh.log` com JSON | |
| Regra isolada | uma falha apenas | alerta 100200; nada novo no TheHive | |
| Limiar | `.\scripts\simular-falhas-ssh.ps1` | alerta 100201 e alerta no TheHive | |
| Analyzer | rodar LocalIpContext no IP do caso | `escopo` privado ou loopback | |
| Duplicata | reenviar o mesmo id | o script registra que o alerta já existia | |

Discussão prevista: se `auth_success` chegar como outro literal que não `false` ou `F`, a 100200 não casa e o ajuste é o campo da regra, não a integração. Se o TheHive responder 401, a chave em `thehive.key` não foi copiada; o passo é rodar de novo `aplicar-chave-thehive.ps1`. Se o Zeek não gravar `ssh.log`, o SSH não passou pela `eth0` dele; o gerador precisa usar `--network soc-lab` e o host `zeek`, como o script já faz.

## 4. Conclusão

O fluxo pedido fica explícito no código: pacote, log JSON, regra com limiar, alerta HTTP, observável e relatório de analyzer. A parte que já rodou de ponta a ponta é a transformação do alerta de exemplo no JSON do TheHive. O restante depende do Docker Desktop nesta máquina.

As dificuldades concretas desta implementação foram estas. A API de alerta do TheHive 5 não é a dos tutoriais antigos do Wazuh com TheHive 4, então a integração teve de ser um script novo em cima de `/api/v1/alert`. O indexer do Wazuh exige certificados próprios, gerados à parte. Zeek dentro do Docker Desktop não vê a LAN do host, e por isso o alvo SSH compartilha a rede do sensor. A pilha oficial atual de TheHive e Cortex, com os heaps de produção, não convive bem com o Wazuh em 16 GB; a escolha foi a linha 5.2 / 3.1.7 com um Elasticsearch 7 pequeno e sem autenticação. Analyzers de reputação pública pedem chave, e o analyzer entregue classifica só o escopo do IP. Por fim, os testes de contêiner ficaram como roteiro porque o Docker não estava instalado no ambiente de preparação. Eles precisam ser executados e colados na seção 3 antes da entrega.

## 5. Bibliografia

MITRE. *Brute Force, T1110*. MITRE ATT&CK. Disponível em: https://attack.mitre.org/techniques/T1110/. Acesso em: 7 dez. 2026.

NIST. *Computer Security Incident Handling Guide*. Special Publication 800-61, Revision 2. Gaithersburg: NIST, 2012. Disponível em: https://nvlpubs.nist.gov/nistpubs/specialpublications/nist.sp.800-61r2.pdf. Acesso em: 7 dez. 2026.

STRANGEBEE. *Deploy with Docker*. Documentação do TheHive. Disponível em: https://docs.strangebee.com/thehive/installation/docker/. Acesso em: 7 dez. 2026.

STRANGEBEE. *Run with Docker*. Documentação do Cortex, 2026b. Disponível em: https://docs.strangebee.com/cortex/installation-and-configuration/run-cortex-with-docker/. Acesso em: 7 dez. 2026.

WAZUH. *Network security monitoring with Wazuh and Zeek*. 16 set. 2025. Disponível em: https://wazuh.com/blog/network-security-monitoring-with-wazuh-and-zeek/. Acesso em: 7 dez. 2026.

WAZUH. *Wazuh Docker deployment*. Documentação corrente, 2026b. Disponível em: https://documentation.wazuh.com/current/deployment-options/docker/wazuh-container.html. Acesso em: 7 dez. 2026.

WAZUH. *localfile*. Referência do ossec.conf, 2026c. Disponível em: https://documentation.wazuh.com/current/user-manual/reference/ossec-conf/localfile.html. Acesso em: 7 dez. 2026.

ZEEK PROJECT. *Zeek documentation*. Disponível em: https://docs.zeek.org/. Acesso em: 7 dez. 2026.

Repositório de configuração usado como base do nó Wazuh, versão 4.12.0, licença GPLv2: https://github.com/wazuh/wazuh-docker/tree/v4.12.0. Acesso em: 7 dez. 2026.
