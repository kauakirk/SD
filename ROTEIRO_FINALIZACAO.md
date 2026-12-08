# Roteiro de Finalização do SOC Distribuído

Data: 7 de dezembro de 2026

## Status Atual ✅

- [x] 4 contêineres rodando (zeek, wazuh, thehive, cortex)
- [x] 8 tentativas SSH com falha registradas no Zeek
- [x] IPs: origem 172.19.0.6 → destino 172.19.0.2:2222

## Passos Restantes

### 1. Verificar/Criar Credenciais

#### TheHive (http://localhost:9000)
- **Usuário**: admin@thehive.local
- **Senha**: Verificar no log inicial ou resetar se necessário
- **Comando para buscar senha**:
  ```powershell
  docker compose logs thehive | Select-String "user:" -Context 2,5
  ```
- Se já foi configurado antes, pode ser necessário usar senha definida anteriormente

#### Cortex (http://localhost:9001)
- **Usuário**: admin
- **Senha**: Verificar no log inicial
- **Comando**:
  ```powershell
  docker compose logs cortex | Select-String "user:" -Context 2,5
  ```

### 2. Criar API Key do TheHive

1. Acesse http://localhost:9000
2. Faça login com admin@thehive.local
3. Vá em **User Settings** (canto superior direito)
4. Clique em **API Keys**
5. Clique em **Create API Key**
6. Dê um nome (ex: "Wazuh Integration")
7. Copie a chave gerada

### 3. Aplicar Chave no Wazuh

Execute o script com a chave copiada:
```powershell
.\scripts\aplicar-chave-thehive.ps1
```

O script vai pedir a chave e salvará em `config/wazuh/integrations/thehive.key`

### 4. Verificar Alertas no Wazuh Dashboard

1. Acesse https://localhost:8443
2. **Usuário**: admin
3. **Senha**: SecretPassword
4. Vá em **Threat Hunting** ou **Security Events**
5. Busque por:
   - Regra 100200 (tentativas individuais)
   - Regra 100201 (agregado de 6+ tentativas)

### 5. Verificar Alerta no TheHive

1. Acesse http://localhost:9000
2. Vá em **Alerts**
3. Procure por alerta com título: `[Wazuh 100201] Varias autenticacoes SSH...`
4. Verifique os observáveis (IPs 172.19.0.6, 172.19.0.2)
5. **TIRE PRINT** desta tela

### 6. Habilitar LocalIpContext no Cortex

1. Acesse http://localhost:9001
2. Faça login como admin
3. Vá em **Organization** → **Analyzers**
4. Procure por **LocalIpContext_1_0**
5. Clique no ícone de engrenagem (configurar)
6. Marque como **Enabled**
7. Salve

### 7. Cadastrar Cortex no TheHive

1. No TheHive, vá em **Platform Management** (ou Admin)
2. Vá em **Cortex Servers**
3. Clique em **Add Cortex Server**
4. Configure:
   - **Name**: Cortex Local
   - **URL**: http://cortex:9001
   - **API Key**: Criar uma API key no Cortex primeiro
5. Salve

#### Criar API Key no Cortex:
1. No Cortex, vá em **Organization** → **Users**
2. Selecione o usuário (ou crie um service account)
3. Clique em **API Key** → **Create**
4. Copie a chave
5. Use essa chave no TheHive

### 8. Rodar Analyzer no IP

1. No TheHive, abra o alerta do Wazuh
2. Clique no observável IP **172.19.0.6**
3. Clique em **Run Analyzers**
4. Selecione **LocalIpContext_1_0**
5. Execute
6. Aguarde o resultado
7. Verifique o resultado:
   - **escopo**: privado (esperado, pois 172.19.x.x é rede Docker)
   - **comentário**: deve indicar que é IP privado
8. **TIRE PRINT** do resultado

### 9. Preencher Seção 3.2 do Relatório

Edite `docs/relatorio.md` e preencha a tabela na seção 3.2 com os resultados obtidos.

Exemplo:
```markdown
| Teste | Procedimento | Resultado esperado | Resultado obtido |
| --- | --- | --- | --- |
| Certificados e compose | `.\scripts\subir.ps1` | serviços em execução | 4 contêineres Up: zeek, wazuh, thehive, cortex |
| TheHive e Cortex | abrir as portas 9000 e 9001 | tela de login | Telas de login acessíveis em localhost:9000 e :9001 |
| Log do Zeek | após script SSH | `ssh.log` com JSON | 8 linhas, todas com auth_success false, origem 172.19.0.6 |
| ... | ... | ... | ... |
```

### 10. Gerar PDF Final

```powershell
python .\scripts\exportar-pdf.py
```

Verifica se `docs/relatorio.pdf` foi atualizado.

### 11. (Opcional) Publicar no GitHub

Se o Kaua pedir:
```powershell
.\scripts\publicar-github.ps1
```

## Comandos Úteis de Verificação

```powershell
# Status dos contêineres
docker compose ps

# Ver logs do Zeek
docker compose logs zeek --tail 50

# Ver logs do Wazuh
docker compose logs wazuh --tail 50

# Ver ssh.log do Zeek
docker compose exec zeek cat /logs/current/ssh.log | ConvertFrom-Json | Format-Table

# Verificar se Wazuh está lendo os logs
docker compose exec wazuh grep "zeek" /var/ossec/logs/ossec.log

# Ver alertas do Wazuh
docker compose exec wazuh grep "100201" /var/ossec/logs/alerts/alerts.json
```

## Problemas Comuns e Soluções

### TheHive não aceita login
- Senha pode ter sido alterada em boot anterior
- Tente resetar: consultar documentação TheHive sobre password reset

### Wazuh não envia alerta para TheHive
- Verificar se chave API está em `/var/ossec/integrations/thehive.key` dentro do contêiner
- Verificar logs: `docker compose logs wazuh | grep -i thehive`

### Cortex não aparece no TheHive
- Verificar se a URL é `http://cortex:9001` (não localhost)
- Verificar se a API key do Cortex está correta

### LocalIpContext não executa
- Verificar se o analyzer está habilitado no Cortex
- Verificar se a imagem `cortexneurons/localipcontext:1.0` existe:
  ```powershell
  docker images | Select-String localip
  ```

## Checklist Final

- [ ] 4 contêineres rodando
- [ ] Login no TheHive funcionando
- [ ] Login no Cortex funcionando
- [ ] API key do TheHive criada e aplicada no Wazuh
- [ ] Alerta visível no Wazuh dashboard (regra 100201)
- [ ] Alerta visível no TheHive
- [ ] Cortex cadastrado no TheHive
- [ ] LocalIpContext habilitado
- [ ] Analyzer executado no IP 172.19.0.6
- [ ] Print do alerta no TheHive
- [ ] Print do resultado do analyzer
- [ ] Seção 3.2 do relatório preenchida
- [ ] PDF regenerado
- [ ] (Opcional) GitHub atualizado
