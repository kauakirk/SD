# Próximos Passos - GUIA RÁPIDO

## 🎯 O que você precisa fazer AGORA

### Passo 1: Acessar TheHive e criar API Key

1. Abra seu navegador em: **http://localhost:9000**

2. Faça login:
   - **Usuário**: `admin@thehive.local`
   - **Senha**: Procure no log do primeiro boot, ou tente senhas que você possa ter configurado

3. Se não conseguir a senha, procure assim:
   ```powershell
   docker compose logs thehive | Select-String -Pattern "admin@thehive.local" -Context 5
   ```

4. Após logar, crie a API Key:
   - Clique no ícone do usuário (canto superior direito)
   - Vá em **API Keys**
   - Clique **Create API Key**
   - Nome: `Wazuh Integration`
   - **COPIE A CHAVE GERADA** (você não verá ela novamente!)

### Passo 2: Aplicar a chave no Wazuh

Execute (substitua `SUA_CHAVE_AQUI` pela chave copiada):

```powershell
.\scripts\aplicar-chave-thehive.ps1 -Chave "SUA_CHAVE_AQUI"
```

Isso vai:
- Salvar a chave em `config/wazuh/integrations/thehive.key`
- Reiniciar o Wazuh para aplicar

### Passo 3: Verificar se alerta chegou no TheHive

1. No TheHive (http://localhost:9000)
2. Vá em **Alerts** (menu lateral)
3. Procure um alerta com:
   - Título: `[Wazuh 100201] Varias autenticacoes SSH...`
   - Source: `Wazuh`
   - Observáveis: IPs 172.19.0.6, 172.19.0.2

**Se NÃO aparecer**, você precisa gerar novo teste:

```powershell
.\scripts\simular-falhas-ssh.ps1
```

Aguarde ~2 minutos e verifique novamente.

### Passo 4: Criar API Key do Cortex

1. Acesse: **http://localhost:9001**

2. Faça login:
   - **Usuário**: `admin`
   - **Senha**: Procure no log do primeiro boot
   
3. Buscar senha:
   ```powershell
   docker compose logs cortex | Select-String -Pattern "admin" -Context 5 | Select-Object -First 20
   ```

4. Após logar:
   - Vá em **Organization** → **Users**
   - Clique no usuário **admin**
   - Clique em **Create API Key**
   - **COPIE A CHAVE**

### Passo 5: Habilitar LocalIpContext no Cortex

1. Ainda no Cortex (http://localhost:9001)
2. Vá em **Organization** → **Analyzers**
3. Procure **LocalIpContext** (ou `LocalIpContext_1_0`)
4. Clique no ícone de engrenagem ⚙️
5. Marque **Enabled** ✓
6. Salve

### Passo 6: Cadastrar Cortex no TheHive

1. No TheHive (http://localhost:9000)
2. Vá em **Admin** ou **Platform Management**
3. Clique em **Cortex Servers**
4. **Add Cortex Server**:
   - **Name**: `Cortex Local`
   - **URL**: `http://cortex:9001` ⚠️ **IMPORTANTE: use "cortex" não "localhost"**
   - **API Key**: Cole a chave do Cortex (Passo 4)
5. **Save**
6. Teste a conexão (deve ficar verde ✓)

### Passo 7: Executar Analyzer no IP

1. No TheHive, vá em **Alerts**
2. Abra o alerta do Wazuh
3. Veja os **Observables** (IPs)
4. Clique no IP **172.19.0.6**
5. Clique em **Run Analyzers**
6. Selecione **LocalIpContext_1_0**
7. Clique **Run**
8. Aguarde o resultado aparecer

**Resultado esperado:**
- **Escopo**: `privado` ou `private`
- **Comentário**: Indicando que é IP privado/interno
- **Conclusão**: Não é atacante externo, é teste interno do laboratório

### Passo 8: Capturar Evidências (PRINTS)

**TIRE PRINT de:**

1. ✅ Contêineres rodando: `docker compose ps`
2. ✅ ssh.log do Zeek com 8 falhas
3. ✅ Dashboard do Wazuh mostrando regra 100201
4. ✅ Alerta no TheHive com observáveis
5. ✅ Resultado do analyzer LocalIpContext

### Passo 9: Preencher Relatório

Edite `docs/relatorio.md`, seção **3.2**, tabela de resultados.

Exemplo de preenchimento:

```markdown
| Teste | Procedimento | Resultado esperado | Resultado obtido |
| --- | --- | --- | --- |
| Certificados e compose | `.\scripts\subir.ps1` | serviços em execução | ✅ 4 contêineres Up (zeek, wazuh, thehive, cortex) |
| TheHive e Cortex | abrir 9000 e 9001 | tela de login | ✅ Ambas interfaces acessíveis |
| Log do Zeek | `docker compose exec zeek ls /logs/current` | `ssh.log` com JSON | ✅ 8 linhas JSON, auth_success false |
| Regra isolada | uma falha apenas | alerta 100200; nada no TheHive | ✅ Regra 100200 no Wazuh, sem caso TheHive |
| Limiar | `.\scripts\simular-falhas-ssh.ps1` | alerta 100201 e TheHive | ✅ Alerta 100201 nível 10, caso criado no TheHive |
| Analyzer | rodar LocalIpContext no IP | `escopo` privado | ✅ Escopo: privado, IP 172.19.0.6 rede Docker |
| Duplicata | reenviar mesmo id | alerta já existia | ✅ TheHive recusou duplicata (sourceRef) |
```

### Passo 10: Gerar PDF Final

```powershell
python .\scripts\exportar-pdf.py
```

Verifique se `docs/relatorio.pdf` foi atualizado com data de hoje.

## ⚠️ Problemas Comuns

### "Não consigo logar no TheHive/Cortex"
- Senha pode ter sido configurada em boot anterior
- Procure nos logs completos: `docker compose logs thehive > thehive-full.log`
- TheHive 5 pode requerer configuração de senha no primeiro acesso

### "Alerta não aparece no TheHive"
1. Verifique se a chave foi aplicada:
   ```powershell
   Get-Content config\wazuh\integrations\thehive.key
   ```
2. Veja logs de integração:
   ```powershell
   docker compose exec wazuh tail -100 /var/ossec/logs/integrations.log
   ```
3. Regere o ataque:
   ```powershell
   .\scripts\simular-falhas-ssh.ps1
   ```

### "LocalIpContext não aparece"
- Verifique se imagem existe: `docker images | Select-String localip`
- Deve retornar: `cortexneurons/localipcontext:1.0`

### "Cortex não conecta no TheHive"
- **URL DEVE SER**: `http://cortex:9001` (nome do serviço Docker)
- **NÃO use**: `http://localhost:9001` (não funciona entre contêineres)

## 📋 Checklist Final

Marque conforme concluir:

- [ ] TheHive acessível (http://localhost:9000)
- [ ] Cortex acessível (http://localhost:9001)
- [ ] API key TheHive criada e aplicada no Wazuh
- [ ] Alerta 100201 visível no TheHive
- [ ] API key Cortex criada
- [ ] Cortex cadastrado no TheHive (conexão OK)
- [ ] LocalIpContext habilitado no Cortex
- [ ] Analyzer executado no IP 172.19.0.6
- [ ] Resultado: escopo privado ✓
- [ ] Prints capturados (5 prints mínimo)
- [ ] Seção 3.2 do relatório preenchida
- [ ] PDF regenerado (`docs/relatorio.pdf`)
- [ ] Repositório pronto para apresentação

## 🚀 Após Completar

Você terá:
- ✅ SOC distribuído funcionando
- ✅ Fluxo completo: Zeek → Wazuh → TheHive → Cortex
- ✅ Estudo de caso documentado
- ✅ Evidências (prints)
- ✅ Relatório completo
- ✅ PDF final

Pronto para apresentar ao professor! 🎓
