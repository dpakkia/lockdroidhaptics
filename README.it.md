<img src="assets/icon.svg" width="64" height="64" alt="">

# LockDroidHaptics

[English](README.md) · **Italiano**

Tweak jailbreak rootless che aggiunge un feedback aptico in stile Android a [LockDroid](https://github.com/julioverne/LockDroid), la schermata di sblocco a sequenza per iOS. Ogni volta che LockDroid accetta un nuovo punto della griglia, il Taptic Engine produce un impulso breve e leggero.

È un pacchetto separato: non modifica LockDroid e si installa o si rimuove in modo indipendente.

## Compatibilità

| | Provato con |
| --- | --- |
| Dispositivo | iPhone 11 (`iPhone12,1`, A13, arm64e) |
| iOS | 18.5 (`22F76`) |
| Jailbreak | Dopamine 3, rootless, ElleKit |
| LockDroid | `com.julioverne.lockdroid` 0.0~beta8, porting rootless dal [repository Alias20](https://alias20.gitlab.io/apt/) |

Altre configurazioni rootless con la stessa build di LockDroid dovrebbero funzionare, ma non sono state provate. Se una versione futura di LockDroid cambia il metodo intercettato, il tweak resta inattivo invece di andare in crash (vedi [Come funziona](#come-funziona)).

## Installazione

1. Verifica che LockDroid funzioni e che tu riesca a sbloccare con il codice normale.
2. Scarica `it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb` dalla pagina [Releases](https://github.com/dpakkia/lockdroidhaptics/releases).
3. Installalo in uno di questi modi:
   - **Sileo**: dall'app File apri il `.deb` con Sileo, aggiungilo alla coda e conferma.
   - **Filza**: apri il `.deb` e tocca **Installa**.
   - **APT**, da una shell root sul dispositivo:
     ```sh
     apt install ./it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb
     ```
4. Esegui un respring (pulsante **Restart SpringBoard** di Sileo, oppure riavvio userspace da Dopamine).

Il pacchetto dipende da `com.julioverne.lockdroid` (>= 0.0~beta8) e da `mobilesubstrate`, fornito da ElleKit su Dopamine.

## Disinstallazione

Rimuovi **LockDroidHaptics** da Sileo, oppure esegui `apt remove it.dpakkia.lockdroidhaptics`, poi fai un respring. LockDroid continua a funzionare come prima.

## Come funziona

La classe `LockDroidSwipeLockView` di LockDroid ha un metodo `-(BOOL)addSelectedNode:(id)node`. Restituisce `YES` quando aggiunge un punto alla sequenza e `NO` quando il punto ne fa già parte. Vale nel [sorgente originale](https://github.com/julioverne/LockDroid/blob/master/lockdroidhook/LockDroidSwipeLockView/LockDroidSwipeLockView.m) ed è stato verificato nel binario del porting rootless (`0.0~beta8`, entrambe le slice): il metodo ha la firma `B24@0:8@16` e il controllo dei duplicati avviene prima dell'inserimento e decide il valore restituito.

Il tweak intercetta solo quel metodo:

1. Chiama l'implementazione originale una sola volta e restituisce il suo risultato senza modificarlo.
2. Se il risultato è `YES` e la chiamata avviene sul thread principale, invoca `selectionChanged` su un `UISelectionFeedbackGenerator` riutilizzato, poi `prepare` per ridurre la latenza dell'impulso successivo.

Ne risulta un solo impulso per ogni nuovo punto, nessun impulso quando il dito resta fermo su un punto o ripassa su un punto già selezionato, e nessuna vibrazione continua. La dimensione della griglia non conta, perché è LockDroid a decidere cosa sia un punto nuovo.

**Ordine di caricamento.** In SpringBoard il tweak può caricarsi prima di LockDroid. Il costruttore rimanda la ricerca della classe alla coda principale. Se la classe non c'è ancora, registra `objc_addLoadImageFunc` e riprova sulla coda principale man mano che vengono caricate nuove immagini, finché non la trova. Se la classe manca o la firma del metodo è diversa, l'hook non viene installato e il tweak non fa nulla.

Il file plist di filtro limita l'iniezione a SpringBoard (`com.apple.springboard`).

## Privacy e sicurezza

Il tweak gira sulla schermata di blocco, perciò fa il minimo indispensabile:

- Non ispeziona mai l'argomento del metodo. Legge solo il risultato booleano.
- Non legge, non memorizza e non registra il codice, la sequenza, le coordinate dei punti o il loro ordine.
- Non cambia il valore restituito da LockDroid né la logica di sblocco, e non tocca Face ID o il codice nativo.
- Nessun accesso alla rete, nessuna preferenza, nessun file scritto, nessun daemon.

Il pacchetto contiene solo `LockDroidHaptics.dylib` (arm64 e arm64e) e il suo plist di filtro, in `/var/jb/Library/MobileSubstrate/DynamicLibraries/`.

## Compilazione dai sorgenti

Servono macOS con Xcode e un SDK iOS, [Theos](https://theos.dev/docs/installation-macos) (con i sottomoduli), `ldid` e `xz`. Theos è previsto in `~/theos`; imposta `THEOS` se si trova altrove. Su macOS usa GNU Make di Homebrew (`gmake`).

```sh
gmake clean
gmake package FINALPACKAGE=1
```

Il pacchetto viene scritto in `packages/it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb`. Impostazioni di build: schema rootless, `arm64` e `arm64e`, target minimo iOS 15.0.

Se la build segnala header o librerie vendor mancanti, aggiorna i sottomoduli di Theos: `git -C "$THEOS" submodule update --init --recursive`.

## Test

Prima di installare, prova lo sblocco con LockDroid, con il codice nativo e con Face ID per avere un riferimento. Dopo installazione e respring, blocca il dispositivo e tieni il volto fuori dal campo di Face ID, così LockDroid resta visibile.

| Prova | Risultato atteso | Stato |
| --- | --- | --- |
| Installazione, respring | SpringBoard riparte normalmente | Verificato |
| Primo punto, poi punti successivi | Un impulso breve per ogni punto nuovo | Verificato |
| Dito fermo su un punto, passaggio su un punto già selezionato | Nessun impulso aggiuntivo | |
| Sequenze lente e rapide | Gli impulsi seguono i punti accettati, senza ritardi né vibrazione continua | |
| Griglie 3×3, 4×4 e 5×5 | Stesso comportamento su ogni misura | |
| Sequenza corretta ed errata | Sblocco e rifiuto invariati | |
| Codice nativo e Face ID | Invariati | |
| Riavvio userspace con Tweak Injection attivo | LockDroid e impulsi tornano | |
| Disinstallazione e respring | Impulsi assenti, LockDroid e sblocco invariati | |

"Verificato" significa provato sul dispositivo indicato in [Compatibilità](#compatibilità). Le altre righe sono le prove ancora da fare per la 0.1.0.

## Problemi e ripristino

- **La griglia funziona ma non senti impulsi.** Controlla che l'installazione sia terminata, che Tweak Injection sia attivo in Dopamine e di aver fatto il respring. Verifica che gli altri feedback di sistema funzionino (Impostazioni › Suoni e feedback aptico › Feedback aptico di sistema). Controlla la versione di LockDroid in Sileo: se una nuova versione ha cambiato il metodo, il tweak resta inattivo.
- **SpringBoard va in crash o entra in Safe Mode.** Apri Sileo, rimuovi `it.dpakkia.lockdroidhaptics` e riavvia SpringBoard. Se i crash lo impediscono, disattiva **Tweak Injection** nelle impostazioni di Dopamine, esegui il riavvio userspace se richiesto, rimuovi il pacchetto e riattiva l'iniezione.
- **L'interfaccia è irraggiungibile.** Esegui il riavvio forzato (Volume su, Volume giù, poi tieni premuto il tasto laterale fino al logo Apple). Il dispositivo riparte senza jailbreak. Sblocca con il codice, riattiva il jailbreak con Dopamine con Tweak Injection disattivato, rimuovi LockDroidHaptics da Sileo, poi riattiva l'iniezione.

## Limitazioni

- Provato su un solo dispositivo e una sola versione di iOS (vedi [Compatibilità](#compatibilità)).
- Dipende dal metodo privato `addSelectedNode:` di LockDroid e dalla sua firma attuale. Un aggiornamento di LockDroid che lo cambia disattiva il tweak finché non viene aggiornato.
- Come la "vibrazione al tocco" di Android, gli impulsi permettono a chi tiene in mano il telefono di contare i punti e percepire il ritmo della sequenza. Non rivelano quali punti.
- Dopo una pausa, il primo impulso può partire da un generatore "a freddo" e arrivare un attimo dopo gli altri.
- Ancora nessuna impostazione: sono previsti feedback diversi per sequenza corretta ed errata, interruttori per i singoli feedback e regolazione dell'intensità.

## Crediti e licenza

- [LockDroid](https://github.com/julioverne/LockDroid) è di julioverne. Il porting rootless è distribuito da [Alias20](https://alias20.gitlab.io/apt/).
- LockDroidHaptics è un progetto indipendente, non affiliato a nessuno dei due. Non contiene codice di LockDroid: ne intercetta un metodo durante l'esecuzione, e LockDroid va installato dalla sua fonte.
- LockDroidHaptics è distribuito con [licenza MIT](LICENSE). La licenza copre solo il codice di questo progetto.
