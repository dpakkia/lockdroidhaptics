<img src="assets/icon.svg" width="64" height="64" alt="">

# LockDroidHaptics

Tweak rootless che aggiunge un breve impulso aptico ogni volta che LockDroid accetta un nuovo punto della griglia. Il pacchetto `it.dpakkia.lockdroidhaptics` si installa e si rimuove separatamente da LockDroid.

La configurazione di riferimento è iPhone 11 (`iPhone12,1`, A13), iOS 18.5 (`22F76`), Dopamine 3 e LockDroid `0.0~beta8` dal [repository Alias20](https://alias20.gitlab.io/apt/). La verifica del Taptic Engine a schermo bloccato richiede l’iPhone fisico.

## Compilazione sul Mac

Servono Xcode con SDK iOS, Theos completo dei sottomoduli, `ldid` e `xz` nel `PATH`. Il progetto usa Theos da `~/theos` per impostazione predefinita. Imposta `THEOS` se la tua copia è altrove. `gmake` è il comando di GNU Make installato tramite Homebrew. Theos include `dm.pl` per creare il DEB su macOS. [Preparare Theos su macOS](https://theos.dev/docs/installation-macos)

```sh
gmake clean
gmake package FINALPACKAGE=1
```

Il DEB di release viene scritto in `packages/it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb`. `iphoneos-arm64` è l’architettura Debian del pacchetto rootless. La dylib contiene entrambe le slice Mach-O, `arm64` e `arm64e`, con iOS 15.0 come target minimo del linker. La build locale è stata eseguita con Xcode 27.2 e SDK iOS 27.2. I file vendor assenti dalla copia di Theos su questo Mac sono stati recuperati dai repository Git locali in copie temporanee passate a `gmake` con `THEOS_VENDOR_INCLUDE_PATH` e `THEOS_VENDOR_LIBRARY_PATH`.

## Hook e riscontro sul porting rootless

Il sorgente di `LockDroidSwipeLockView` restituisce `YES` da `addSelectedNode:` dopo aver aggiunto un nodo e `NO` per un nodo già presente. Il controllo statico del DEB pubblico di Alias20 conferma il filtro `com.apple.springboard` e la firma `B24@0:8@16` del metodo in entrambe le slice. Il disassemblato `arm64e` conferma che il controllo del duplicato precede l’inserimento e determina il valore di ritorno. Il DEB analizzato è `com.julioverne.lockdroid_0.0~beta8_iphoneos-arm64.deb`, SHA-256 `c0edc1351198d22bf39395d06ad4ae2bc746a9d5e5d5c3ec59d9424c8b3a91ce`. [Sorgente originale](https://github.com/julioverne/LockDroid/blob/master/lockdroidhook/LockDroidSwipeLockView/LockDroidSwipeLockView.m) · [Indice APT di Alias20](https://alias20.gitlab.io/apt/Packages)

Logos installa l’hook tramite `MSHookMessageEx`, fornito dall’interfaccia compatibile con Substrate di ElleKit. Il costruttore rimanda il controllo alla coda principale, così può trovare la classe anche se LockDroid viene caricato dopo LockDroidHaptics durante l’avvio di SpringBoard. Se la classe manca, `objc_addLoadImageFunc` segnala le librerie al termine della scansione del runtime Objective-C. Il controllo viene quindi ripetuto sulla coda principale. Una firma assente o diversa lascia l’hook inattivo.

L’hook invoca il metodo originale una volta e restituisce il suo stesso risultato. Solo per `YES` e sul thread principale invoca `selectionChanged` su un `UISelectionFeedbackGenerator` riutilizzato. Dopo ogni impulso, `prepare` riduce la latenza del successivo se arriva a breve. Il primo punto dopo una pausa può usare il generatore a freddo. [UISelectionFeedbackGenerator](https://developer.apple.com/documentation/uikit/uiselectionfeedbackgenerator) · [UIFeedbackGenerator.prepare()](https://developer.apple.com/documentation/uikit/uifeedbackgenerator/prepare())

L’argomento del metodo viene inoltrato all’implementazione originale senza ispezionarlo. Il tweak usa solo il risultato booleano e lascia a LockDroid la gestione dei punti, della dimensione della griglia e dell’autenticazione. Il pacchetto contiene la dylib e il filtro di SpringBoard. L’implementazione è originale e la licenza MIT si applica al codice di questo progetto.

## Installazione e rimozione

Prima del test, verifica che LockDroid sia operativo e che tu possa sbloccare l’iPhone con il codice nativo. Tieni attivi Dopamine e **Tweak Injection** durante il test. Trasferisci il DEB sull’iPhone e usa uno di questi metodi.

- **Sileo**. In File, condividi il `.deb` con Sileo, aggiungilo alla coda e conferma l’installazione. [Installazione di un DEB locale con Sileo](https://ios.cfw.guide/troubleshooting/)
- **Filza**. Apri il `.deb` e scegli **Installa** con LockDroid ed ElleKit già presenti.
- **APT**. In una shell con privilegi root sull’iPhone, spostati nella cartella del file ed esegui il comando seguente.

```sh
apt install ./it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb
```

Al termine, esegui un respring. Usa il pulsante **Restart SpringBoard** di Sileo se compare, oppure esegui un riavvio userspace da Dopamine.

Per disinstallarlo, rimuovi **LockDroidHaptics** da Sileo oppure usa questo comando e poi esegui un respring.

```sh
apt remove it.dpakkia.lockdroidhaptics
```

## Test su iPhone 11

Sul Mac è stato verificato il codice generato da Logos con sostituti di LockDroid, ElleKit e del generatore aptico. Le prove coprono i due ordini di caricamento, classe e metodo assenti, firma incompatibile, punti nuovi e duplicati e chiamate fuori dal thread principale.

Prima dell’installazione, prova lo sblocco con LockDroid, con il codice nativo e con Face ID per avere un riferimento. Dopo l’installazione e il respring, esegui i controlli seguenti con l’iPhone bloccato. Per le prove sulla griglia, tieni il volto fuori dal campo di Face ID affinché LockDroid resti visibile.

| Prova | Risultato atteso |
| --- | --- |
| Primo punto, dopo aver lasciato inattiva la schermata | Un impulso breve quando LockDroid evidenzia il punto. |
| Punti successivi | Un impulso per ciascun nuovo punto evidenziato. |
| Dito fermo sul punto e ritorno su un punto già evidenziato, nello stesso gesto | Nessun impulso aggiuntivo. |
| Gesto lento e gesto rapido | Gli impulsi seguono i punti che LockDroid accetta. Verifica latenza, eventuali impulsi persi e assenza di vibrazione continua. |
| Griglie 3×3, 4×4 e 5×5 | Per ogni misura disponibile nelle impostazioni di LockDroid, ripeti le prove sui punti nuovi e duplicati. |
| Sequenza corretta ed errata | Lo sblocco e il rifiuto si comportano come nella prova iniziale. Il feedback resta quello dei singoli punti. |
| Codice nativo e Face ID | Entrambi seguono il comportamento della prova iniziale. |
| Userspace reboot con Tweak Injection attivo | LockDroid torna operativo e il feedback ricompare. |
| Disinstallazione e respring | LockDroid resta operativo, gli impulsi aggiunti spariscono e codice nativo e Face ID funzionano come prima. |

## Troubleshooting e ripristino

- **La griglia funziona ma non senti impulsi.** Controlla che l’installazione sia completata, che Tweak Injection sia attivo e che ci sia stato un respring. Controlla anche se gli altri feedback di sistema si sentono e verifica la versione di LockDroid in Sileo. Un aggiornamento con firma incompatibile lascia il tweak inattivo. Se il problema si verifica solo sulla griglia bloccata, resta da verificare la disponibilità dell’aptica UIKit in quel contesto.
- **SpringBoard va in crash o entra in Safe Mode.** Apri Sileo, rimuovi `it.dpakkia.lockdroidhaptics` e riavvia SpringBoard. Se il crash continua a impedire l’accesso, quando Dopamine è raggiungibile disattiva **Tweak Injection** nelle impostazioni, esegui il riavvio userspace se richiesto e rimuovi il pacchetto da Sileo. Riattiva l’iniezione dopo la rimozione. [Impostazione Tweak Injection in Dopamine](https://github.com/opa334/Dopamine/issues/594)
- **L’interfaccia è irraggiungibile.** Su iPhone 11 premi e rilascia rapidamente Volume su, poi Volume giù, quindi tieni premuto il tasto laterale fino al logo Apple. Sblocca con il codice nativo e riattiva Dopamine con **Tweak Injection** disattivato. Rimuovi LockDroidHaptics da Sileo, poi riattiva l’iniezione. [Riavvio forzato secondo Apple](https://support.apple.com/guide/iphone/force-restart-iphone-iph8903c3ee6/ios)

Il comportamento fisico, l’intensità e la latenza effettiva restano da verificare su iOS 18.5 con Dopamine 3. L’esito corretto o errato della sequenza, le preferenze e l’intensità regolabile sono fuori dall’MVP e si possono valutare dopo il collaudo.
