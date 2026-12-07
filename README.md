# SOC distribuído

Laboratório do trabalho prático: Zeek, Wazuh, TheHive e Cortex, um papel por serviço, com as dependências de cada um na mesma rede Docker `soc-lab`. A documentação para entrega está em `docs/relatorio.md`.

As senhas abaixo são as de demonstração publicadas no repositório `wazuh-docker` 4.12.0 e as senhas locais deste laboratório. Não use esta stack fora da sua máquina.

| Serviço | Endereço | Usuário | Senha |
| --- | --- | --- | --- |
| Wazuh Dashboard | https://localhost:8443 | admin | SecretPassword |
| API do Wazuh | https://localhost:55000 | wazuh-wui | MyS3cr37P450r.*- |
| TheHive | http://localhost:9000 | admin@thehive.local | impressa no primeiro log |
| Cortex | http://localhost:9001 | admin | impressa no primeiro log |
| SSH do alvo | localhost:2222 | lab | lab-correta |

## Subir

1. Instale o [Docker Desktop](https://www.docker.com/products/docker-desktop/) e deixe pelo menos 8 GB de RAM para a VM do WSL.
2. No PowerShell, na pasta deste projeto:

```powershell
.\scripts\subir.ps1
```

3. Espere Cassandra, Elasticsearch e o indexer ficarem estáveis (`docker compose ps`). A primeira subida do TheHive cria o usuário administrador e escreve a senha no log:

```powershell
docker compose logs thehive
docker compose logs cortex
```

4. No TheHive, crie uma API key para o usuário administrador (Organization settings, ou o usuário `admin`, opção de renovar a chave). Grave a chave e reinicie o manager:

```powershell
.\scripts\aplicar-chave-thehive.ps1 -Chave "cole-a-chave"
```

5. No Cortex, habilite o analyzer `LocalIpContext` 1.0. A imagem local `cortexneurons/localipcontext:1.0` é construída pelo `subir.ps1`.
6. No TheHive, em Cortex, cadastre o servidor `http://cortex:9001` com a API key criada no Cortex.

## Estudo de caso

O script manda oito logins SSH com senha errada para o alvo deste laboratório. Não aponta para nenhum host fora da rede `soc-lab`.

```powershell
.\scripts\simular-falhas-ssh.ps1
```

O Zeek grava `ssh.log`. O agente `sensor-zeek` entrega o JSON ao manager. Seis falhas do mesmo IP em 120 segundos disparam a regra `100201`, e só essa regra abre alerta no TheHive. No caso, rode o analyzer no IP observável. O IP do laboratório é privado: o relatório do analyzer deixa isso explícito para o analista não tratar o teste como ataque externo.

## Teste que não precisa do Docker

```powershell
python .\scripts\testar-mapeamento.py
```

## PDF

```powershell
python .\scripts\exportar-pdf.py
```

O PDF sai em `docs/relatorio.pdf` se o Microsoft Edge estiver instalado. Antes de entregar, preencha na seção 3 os resultados obtidos na sua máquina e inclua os prints da apresentação.

## Equivalência com quatro máquinas

| Máquina | O que roda |
| --- | --- |
| Sensor | `zeek` e o SSH que compartilha a rede dele |
| Wazuh | indexer, manager, dashboard e o agente |
| TheHive | `thehive` e Cassandra |
| Cortex | `cortex` e o Elasticsearch 7 compartilhado com o TheHive |

Indexer, Cassandra e Elasticsearch não são as quatro ferramentas do enunciado. Ficam no nó da aplicação que os usa.
