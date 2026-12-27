# Orfea: tutte le funzioni

Documento di partenza per il sito di promozione. Ogni funzione è stata ricontrollata nel codice il 27 dicembre 2026 (versione 1.0).
I nomi tra virgolette o in **grassetto inglese** sono quelli che si leggono nell'app in inglese: usarli così com'è scritto.

**Prima di scrivere il sito, leggere le sezioni [Cosa non dire](#cosa-non-dire) e [Da decidere](#da-decidere).**

## Indice

1. [In breve](#in-breve)
2. [Le figate da mettere in prima pagina](#le-figate-da-mettere-in-prima-pagina)
3. [Server](#server)
4. [Motore audio e qualità](#motore-audio-e-qualità)
5. [Equalizzatore e dispositivi](#equalizzatore-e-dispositivi)
6. [Player](#player)
7. [Testi e traduzioni](#testi-e-traduzioni)
8. [Home](#home)
9. [Libreria, ricerca e playlist](#libreria-ricerca-e-playlist)
10. [Wallpaper Studio](#wallpaper-studio)
11. [Personalizzazione](#personalizzazione)
12. [Download e offline](#download-e-offline)
13. [iPhone](#iphone)
14. [iPad](#ipad)
15. [Mac](#mac)
16. [Apple Watch](#apple-watch)
17. [Widget, Centro di Controllo e Siri](#widget-centro-di-controllo-e-siri)
18. [Privacy](#privacy)
19. [Lingue](#lingue)
20. [Cosa non dire](#cosa-non-dire)
21. [Da decidere](#da-decidere)
22. [Materiale pronto](#materiale-pronto)

## In breve

- **Cos'è:** un player musicale nativo per chi ha la propria musica su un proprio server.
- **Server:** Plex, Jellyfin, Navidrome e gli altri compatibili con Subsonic.
- **Dispositivi:** iPhone, iPad, Mac e Apple Watch, tutti con sistema 26 o successivo.
- **Per chi:** chi ha rippato, etichettato e ordinato la sua musica per anni e vuole ascoltarla con un'app all'altezza.
- **Tecnica:** Swift 6 e SwiftUI, aspetto Liquid Glass, motore audio proprio.
- **Frase usata finora:** "Your music, from your own server, on all your Apple devices."

Orfea non contiene e non vende musica: suona quella che la persona ha già sul suo server.

## Le figate da mettere in prima pagina

In ordine di forza, secondo me:

1. **Lossless adattato a dove ascolti ("Optimized").** Le cuffie Bluetooth non possono usare un file a 192 kHz: Orfea lo chiede al server a 48 kHz, sempre lossless. Circa il 70% di dati in meno (stima), e nulla perso fino alla compressione del Bluetooth stesso.
2. **Signal Path.** Mostra passo per passo cosa succede alla musica, dal file alle cuffie, e dice chiaramente quando è bit-perfect.
3. **Wallpaper Studio.** Trasforma una canzone o un album in uno sfondo disegnato dal suo suono.
4. **Equalizzatore che riconosce le cuffie.** Dieci bande sopra lo spettro dal vivo, e ogni dispositivo ricorda il suo suono.
5. **Testi sincronizzati con traduzione sul dispositivo**, riga per riga.
6. **Una Home da comporre**, con 13 tipi di componenti e 8 stili, Cover Flow e vinili compresi.
7. **Tre server, una sola app**, e si passa dall'uno all'altro senza rifare l'accesso.
8. **Un'app vera su ogni schermo**: un Mac da Mac, un iPad da iPad, un Watch che suona anche senza iPhone.
9. **Nessun account, nessuna analisi, nessun tracciamento.**

## Server

### Accesso

- **Plex:** si approva su plex.tv, la password non passa mai dall'app. Orfea trova da sola il server e sceglie l'indirizzo migliore: prima la rete locale, poi da remoto, il relay per ultimo.
- **Jellyfin:** Quick Connect (un codice da approvare) oppure nome utente e password.
- **Navidrome e Subsonic**, in tre modi:
  - nome utente e password;
  - chiave API (Navidrome 0.65 o successivo);
  - single sign-on con OpenID Connect (Navidrome 0.66 con il plugin OIDC). Si apre la finestra sicura del browser, quindi funzionano anche le **passkey**.

### Più server

- Orfea ricorda tutti i server a cui si è fatto l'accesso.
- Si cambia da **Settings ▸ Change Server**, senza rifare l'accesso.
- Download, coda, ricerche recenti e widget restano separati per ogni server.

### Cosa funziona dove

| | Plex | Jellyfin | Navidrome / Subsonic |
|---|:---:|:---:|:---:|
| Sfogliare e cercare | ✅ | ✅ | ✅ |
| Creare e modificare playlist | ✅ | ✅ | ✅ |
| Streaming del file originale, lossless compreso | ✅ | ✅ | ✅ |
| "Adapt to Audio Output" | ✅ | ✅ | ✅ se il server ha l'estensione OpenSubsonic `transcoding` (Navidrome 0.64 o successivo) |
| Qualità ridotte | ✅ | ✅ | ✅ |
| Download | ✅ | ✅ | ✅ |
| Preferiti | ✅ | ✅ | ✅ |
| Testi sincronizzati | ✅ | ✅ | ✅ |
| Volume uniforme | ✅ | ✅ | ✅ |
| Barra a forma d'onda | ✅ dall'analisi di Plex | ✅ calcolata sul dispositivo | ✅ calcolata sul dispositivo |
| Biografie degli artisti | ✅ | ✅ se il server le ha | ✅ se il server le ha |
| Singoli, EP e live in sezioni separate | ✅ | no | ✅ se il server li distingue |
| Cronologia degli ascolti | ✅ dal server | ✅ tenuta sul dispositivo | ✅ tenuta sul dispositivo |
| Ascolti comunicati al server | ✅ | ✅ | ✅ scrobble |
| Apple Watch | ✅ | ✅ | ✅ |

Playlist, testi e preferiti sono quelli del server: ciò che si crea in Orfea si ritrova nelle altre app collegate allo stesso server.

## Motore audio e qualità

### Il motore

- **Motore audio proprio**, costruito su `AVAudioEngine`, con un lettore FLAC scritto apposta.
- **FLAC fino a 24 bit / 192 kHz**, così com'è.
- Suonano così come sono anche **ALAC, WAV, AIFF, MP3, AAC e Opus**.
- Quello che Orfea non legge (WavPack, WMA, file surround…) lo converte il server: in FLAC se è lossless, altrimenti in MP3.
- **Gapless:** il brano successivo è già pronto prima che finisca quello in corso. Gli album dal vivo e i mix scorrono senza pause.
- **Crossfade** da 2 a 12 secondi, mai tra due brani dello stesso album.
- **Posizione esatta:** si salta in qualsiasi punto con precisione, in streaming e nei file scaricati.
- Se la connessione cade, riprova da dove era rimasto.
- Alla riapertura ritrova coda e posizione.

### Volume uniforme ("Normalize Volume")

- Porta i brani allo stesso volume, usando i dati del server (analisi di Plex o Jellyfin, ReplayGain).
- Dove il server non ha dati, **Orfea misura i brani da sola** con lo standard ITU-R BS.1770, in Wi-Fi e mentre ne suonano altri, poi se lo ricorda.
- I brani di un album ascoltato di seguito ricevono tutti la stessa correzione, così l'album **mantiene il suo equilibrio**.

### Lossless adattato all'uscita ("Adapt to Audio Output")

- Con la qualità Original, il server manda FLAC alla frequenza più alta che l'uscita può usare.
- 48 kHz per Bluetooth, AirPlay, HDMI, auto e altoparlanti di iPhone e iPad.
- Con un cavo o un dispositivo USB, Orfea scopre fin dove arriva e si regola. Sul Mac segue l'uscita impostata.
- Il player mostra l'etichetta **Optimized** e il Signal Path spiega perché.
- I file fino a 48 kHz e i download non vengono toccati.
- È spento all'inizio: si accende dalle impostazioni.

### Signal Path

Si apre toccando l'etichetta della qualità nel player. Mostra, in ordine:

- il **file** di partenza (formato, bit, frequenza);
- come **arriva**: originale, Optimized o convertito dal server;
- cosa gli succede: volume uniforme con i dB esatti, equalizzatore, cambio di frequenza;
- **dove suona** e a quale frequenza reale.

In fondo c'è un verdetto in parole semplici, per esempio **"Bit-perfect"**, "Lossless up to Bluetooth", "Lossless, equalized" o "Optimized for this output".

### Qualità di streaming

- Scelta separata per Wi-Fi e rete cellulare: **Original, 320, 192 o 128 kbps**.
- All'inizio: Original in Wi-Fi, 320 kbps su cellulare.
- Etichette "Lossless" e "Hi-Res Lossless" su album e player.

## Equalizzatore e dispositivi

### Equalizzatore

- **Dieci bande** da 32 Hz a 16 kHz, ±12 dB, da trascinare **sopra lo spettro dal vivo** della musica.
- La curva disegnata è quella vera, come la suona il motore.
- **Venti profili pronti:** Flat, Bass Boost, Deep Bass, Less Bass, Treble Boost, Less Treble, Vocals, Loudness, Acoustic, Classical, Electronic, Hip-Hop, Jazz, Pop, R&B, Rock, Small Speakers, In the Car, Late Night, Spoken Word.
- Ogni profilo si può ritoccare, ripristinare o salvare come proprio, con un nome.
- Abbassa il livello solo di quanto serve, perché alzando una banda il suono non distorca.
- Spento, non tocca un solo campione.
- È a un tocco nel player, oppure si nasconde dalle impostazioni.

### Dispositivi

- Orfea **ricorda ogni dispositivo** su cui si ascolta: cuffie, casse, schermi, auto e il dispositivo stesso.
- Ognuno ha il suo **profilo dell'equalizzatore, nome e icona**, con decine di simboli tra cui scegliere.
- Quando si cambia uscita il suono si adatta. Si sceglie come: in silenzio, con un breve avviso, chiedendo prima, oppure un suono unico per tutti.
- Le stesse cuffie in Bluetooth e via cavo si possono **unire** in un solo dispositivo.
- Riconosce dal nome AirPods, AirPods Pro, AirPods Max, HomePod, Beats e altri, e ne mostra il simbolo giusto.

## Player

- Si **apre dal mini player** con uno zoom e si chiude trascinandolo giù.
- Sfondo animato con i **colori della copertina**.
- **Barra a forma d'onda** disegnata dal volume reale del brano.
- **Visualizzatori dal vivo**: Spectrum, Wave e Halo, che fa brillare la copertina con i bassi.
- **Up Next:** riordinare trascinando, togliere, svuotare, casuale, ripeti tutto o uno. "Play Next" e "Add to Queue" da ogni menu.
- Togliendo la riproduzione casuale torna l'ordine originale.
- Toccando titolo o artista si va all'album o all'artista.
- Stella dei preferiti, che si può nascondere.
- Schermata di blocco, Dynamic Island, Centro di Controllo, AirPlay e comandi dalle cuffie.

## Testi e traduzioni

- **Testi sincronizzati**: la riga cantata è luminosa, le altre sfumate, e tutto scorre da solo.
- Toccando una riga si salta a quel punto.
- **Traduzione sotto ogni riga**, fatta sul dispositivo con il framework Translation di Apple.
- Mentre un brano suona, traduce già il successivo.
- Testi e traduzioni restano salvati: la volta dopo ci sono subito, i testi anche offline.
- Tre dimensioni del testo.
- Si traducono anche le **biografie degli artisti**.

## Home

La Home è fatta di componenti da aggiungere, ordinare, nascondere e rinominare. Lo stesso tipo si può usare più volte.

**13 tipi**

| Nome nell'app | Cosa mostra |
|---|---|
| Featured | Grandi schede: cosa stavi ascoltando, le novità, cosa riscoprire |
| Recently Played | Gli album ascoltati da poco |
| Recently Added | Gli ultimi arrivati |
| Most Played | Album, artisti o canzoni più ascoltati: settimana, mese, anno o sempre |
| Favorite Songs | Le canzoni preferite |
| Your Top Artists | Gli artisti più ascoltati |
| Album of the Day | Un album diverso ogni giorno |
| On This Day | Cosa ascoltavi in questa data negli anni passati |
| Genre | Un genere scelto, o uno diverso ogni giorno |
| Decade | Un decennio scelto, o uno diverso ogni giorno |
| Rediscover | Album ascoltati una volta e poi dimenticati |
| Never Played | Album mai ascoltati |
| Your Playlists | Le playlist |

**8 stili:** Carousel, **Cover Flow** in 3D con i riflessi, Grid, Mosaic, Ranked List, **Vinyl** con i dischi che escono dalla custodia, Large, Spotlight. Non tutti gli stili valgono per tutti i tipi. Si scelgono anche tre dimensioni e il numero di elementi (6, 12 o 24).

**Si apre subito:** Orfea ricorda l'ultima connessione, tiene le copertine sul dispositivo e ha la Home pronta prima che la rete risponda.

## Libreria, ricerca e playlist

### Pagine

- **Album e artisti prendono i colori dalle loro immagini**, con transizioni a zoom dalla copertina toccata.
- **Pagina artista:** foto grande, canzoni più note, ultima uscita, discografia completa e biografia. Singoli, EP e live stanno in sezioni proprie, dove il server li distingue.
- Con **Expose** si legge tutta la discografia, con i brani di ogni album uno sotto l'altro.
- Album divisi per disco, con genere, anno, qualità e durata.

### Elenchi

- Elenco, griglia o **parete di copertine**, in tre densità e tre dimensioni.
- Ordinamento per titolo, artista, album, anno, aggiunti di recente, ascoltati di recente, più ascoltati o a caso.
- Filtri: preferiti, ascoltati, mai ascoltati.
- Indice alfabetico laterale, generi e decenni.

### Ricerca

- Risultati mentre si scrive, tutti insieme o solo artisti, album, canzoni o playlist.
- Ricerche recenti, separate per ogni server.

### Playlist

- Creare, rinominare, riordinare ed eliminare dall'app, sul server.
- Si aggiungono canzoni, album interi o altre playlist, da qualsiasi menu.

## Wallpaper Studio

Da **Create Wallpaper…**, nel menu di ogni canzone o album. Orfea ascolta la musica e la disegna.

- **9 stili**
  - dal suono: **Spectrum, Ridges, Grooves, Bars, Waves**;
  - dalla copertina: **Aura, Dots, Poster**;
  - dal testo: **Verse**, una riga della canzone.
- **4 palette:** From the Cover, Night, Paper, Black & White.
- **5 formati**, esportati in PNG:

| Formato | Pixel |
|---|---|
| iPhone | 1320 × 2868 |
| iPad | 2064 × 2752 |
| Mac | 3840 × 2160 |
| Ultrawide | 3440 × 1440 |
| Square | 2160 × 2160 |

- Il **dado** crea una variante nuova, negli stili che lo permettono.
- L'anteprima mostra dove cadono data e ora nella schermata di blocco.
- Su iPhone e iPad si salva in Foto o si condivide. Sul Mac si salva o si **imposta subito come sfondo**.
- Per ascoltare usa uno stream leggero: un album richiede secondi, non minuti.

## Personalizzazione

Tutto da **Personalization**, con anteprima dal vivo.

- **6 temi del player**, un tocco ciascuno: **Classic, UltraBlur, Vinyl, Club, Night, Editorial**.
- Oppure una combinazione propria:

| Parte | Scelte |
|---|---|
| Sfondo | Gradient, UltraBlur, Aurora, Solid, Black |
| Copertina | Rounded, Square, Circle, Vinyl (il disco gira davvero) |
| Barra | Bar, Waveform, Line |
| Visualizzatore | Off, Spectrum, Wave, Halo |
| Comandi | Classic, Glass, Minimal |
| Carattere | Default, Round, Serif, Mono |
| Titolo | a sinistra o centrato |

Temi e combinazioni valgono su iPhone, iPad e Mac.

- **11 colori d'accento:** quello di Orfea, più Red, Orange, Yellow, Green, Mint, Teal, Blue, Indigo, Purple e Graphite.
- **Barra delle schede dell'iPhone:** da una a quattro schede a scelta tra sette, icone piene o a contorno, con o senza nomi. Il colore può seguire la copertina in riproduzione.
- **Pagina Libreria dell'iPhone** in tre versioni: Tiles, Tabs, Wall.
- **Barra laterale di Mac e iPad:** sezioni, ordine, dimensione e quattro stili di icone.

## Download e offline

- Album, playlist o singole canzoni.
- **Qualità dei download separata** da quella dello streaming: Original, 320, 192 o 128 kbps.
- Si vede quando partono, a che punto sono e se falliscono, e si possono fermare.
- Su rete cellulare solo se lo si permette.
- **Senza connessione** Orfea mostra la musica scaricata, con il player completo.

## iPhone

- Mini player dentro la barra delle schede.
- **Player in orizzontale:** ruota solo il player, il resto dell'app resta dritto. Si può disattivare.
- Libreria in tre versioni e barra delle schede su misura.

## iPad

- **Barra laterale** con ricerca, libreria, elementi recenti e playlist.
- Il colore della copertina **scende dall'alto** su tutta la pagina, barra laterale compresa.
- **Player fluttuante** in basso, con testi e coda in una scheda di vetro accanto alla pagina.
- Player a schermo intero con testi o coda accanto alla copertina.
- Artisti affiancati ai loro album, generi e tabella delle canzoni.
- Quando la finestra è stretta, passa alle schede dell'iPhone.

## Mac

Un'app per Mac vera, non un iPad allargato.

- Finestra con **barra laterale personalizzabile**, dove si fissano album, artisti e playlist.
- **Player fluttuante** con testi e coda accanto alla pagina.
- **Now Playing** a tutta finestra.
- **MiniPlayer:** la copertina in una piccola finestra, con testi o coda sotto a richiesta.
- **Player nella barra dei menu**, raggiungibile da qualsiasi app.
- Comandi anche dall'icona nel Dock.
- **Tabella delle canzoni** con colonne ordinabili, anche anno e ascolti.
- Artisti e generi da scorrere con la tastiera.
- Scorciatoie: spazio per play e pausa, ⌘F per cercare, ⌘1–9 per le sezioni, ⌘→ e ⌘← per cambiare brano, ⌘L per il brano in corso, ⌥⌘L testi, ⌥⌘U coda, ⌥⌘E equalizzatore, ⇧⌘F Now Playing.

## Apple Watch

- **Suona da solo**, senza iPhone vicino: in streaming (Wi-Fi o cellulare) o dai download, verso cuffie Bluetooth.
- **Oppure fa da telecomando** per l'iPhone. Cambiando dispositivo, coda e posizione si spostano con la musica.
- **Nessun accesso da fare:** segue il server aperto sull'iPhone. Solo per Plex c'è anche il collegamento con un codice, senza iPhone.
- Home, artisti, album, playlist, download e **ricerca** (scrittura, tastiera o dettatura).
- **Lettere con la Digital Crown:** girandola in fretta, la lista passa da una lettera all'altra.
- Volume con la Digital Crown nel player, colorato dalla copertina.
- Album inviati dall'iPhone con **Download to Apple Watch**, o scaricati direttamente.
- Qualità proprie, 320 kbps all'inizio e Original a richiesta.
- **Complicazioni** in quattro formati (rettangolare, circolare, ad angolo, in linea), utilizzabili anche nella **Raccolta smart**.

## Widget, Centro di Controllo e Siri

Per iPhone e iPad.

| Widget | Schermata Home | Schermata di blocco |
|---|---|---|
| Now Playing, con play, pausa e salto | piccolo, medio, grande | sì, tre formati |
| Album of the Day | piccolo, medio, grande | sì |
| Recently Played | piccolo, medio, grande | no |
| Top This Month | medio, grande | no |
| Shuffle Favorites | piccolo | sì |

- **Centro di Controllo:** Play or Pause e Shuffle Favorites.
- **Comandi Rapidi:** play o pausa, brano successivo, brano precedente, preferiti in casuale.
- **Siri:** "Hey Siri, play *Off the Wall* by Michael Jackson on Orfea". Cerca sul server e suona. Si sceglie:
  - se un nome è sia album sia canzone: l'album, la canzone o chiedere;
  - per un artista: le canzoni più note o tutto in casuale;
  - le versioni in studio prima di live, demo e remix, e l'album originale prima delle raccolte.

## Privacy

- **Nessun account Orfea, nessuna analisi, nessun tracciamento.** Il manifesto privacy dichiara zero dati raccolti.
- L'app parla solo con il server della persona, e con plex.tv per l'accesso a Plex.
- **Le password non vengono mai salvate.** Restano solo token o chiavi API, nel Portachiavi.
- Traduzioni, misura del volume e forma d'onda si fanno sul dispositivo.
- Per salvare gli sfondi, Orfea chiede solo di *aggiungere* a Foto, senza poterle leggere.

## Lingue

**14 lingue**, nell'app, nei widget e sul Watch: inglese, italiano, spagnolo, francese, tedesco, portoghese (Brasile), olandese, polacco, svedese, turco, russo, giapponese, coreano, cinese semplificato.

## Cosa non dire

Il sito non deve promettere queste cose:

- **CarPlay:** non c'è ancora un'app per CarPlay. In auto si ascolta normalmente via Bluetooth o cavo.
- **App Store o TestFlight:** Orfea non è ancora scaricabile. Niente badge dell'App Store e niente "Scarica ora".
- **Voti da 1 a 5 stelle:** nell'app si mettono solo i preferiti.
- **Widget sul Mac:** ci sono solo su iPhone e iPad.
- **"Lossless via Bluetooth":** il Bluetooth comprime sempre. Dire "lossless fino al Bluetooth".
- **Bit-perfect sempre:** vale solo con uscita adatta, equalizzatore spento e volume uniforme spento (quest'ultimo è acceso all'inizio).
- **Equalizzatore, Signal Path o volume uniforme sul Watch:** lì non ci sono.
- **Una libreria unica da più server:** i server si usano uno alla volta.
- **Radio, mix automatici, scrobbling a Last.fm dall'app:** non ci sono (Navidrome può farlo da sé).
- **Android, Windows, web, Apple TV, Vision Pro:** non ci sono.
- **Open source:** il codice su GitHub è visibile, ma il progetto non ha ancora una licenza.
- **Recensioni, numeri di utenti o premi:** non ce ne sono, quindi non vanno inventati.

Marchi e immagini:

- Orfea è un progetto indipendente, **non affiliato ad Apple, Plex Inc., Jellyfin o Navidrome**: metterlo nel piè di pagina.
- "UltraBlur" è un nome reso noto da Plexamp e "Cover Flow" da Apple: meglio non usarli nei titoli del sito.
- Gli screenshot mostrano **copertine e foto di artisti vere**, che appartengono ai rispettivi proprietari. Per il sito pubblico conviene valutare immagini con musica a licenza libera.

## Da decidere

Informazioni che mancano e che servono al sito. Chiederle a Giuseppe, senza inventarle:

- Lingua del sito: solo inglese, italiano e inglese, altro?
- Pulsante principale: lista d'attesa, "Presto su TestFlight" o link a GitHub?
- Prezzo: gratis, a pagamento, acquisto unico?
- Data di uscita.
- Dominio e contatto per l'assistenza.
- Pagina della privacy, che servirà anche per l'App Store.

## Materiale pronto

**Colore del marchio:** rosso Orfea, `#FA2D48`. L'icona è una nota nera su fondo chiaro.

**Stile:** vicino ad Apple Music, molto spazio, copertine protagoniste, vetro traslucido, colori presi dalle copertine.

**Icona:** il vettoriale è in `Orfea/Resources/AppIcon.icon/Assets/SVG Image.svg`. `Docs/Images/icon.png` è solo 152 × 152.

**Screenshot**, in `Docs/Images/`:

| File | Contenuto | Pixel |
|---|---|---|
| `iphone-home.jpg` | Home | 554 × 1200 |
| `iphone-album.jpg` | Pagina di un album | 554 × 1200 |
| `iphone-albums.jpg` | Album a griglia | 554 × 1200 |
| `iphone-artist.jpg` | Pagina di un artista | 554 × 1200 |
| `iphone-player.jpg` | Player | 554 × 1200 |
| `iphone-signal.jpg` | Signal Path | 554 × 1200 |
| `iphone-studio.jpg` | Wallpaper Studio | 554 × 1200 |
| `iphone-themes.jpg` | Temi del player | 554 × 1200 |
| `ipad-home.jpg`, `ipad-album.jpg`, `ipad-player.jpg` | iPad | 1600 × 1167 |
| `mac-album.png`, `mac-player.png` | Mac | 1180 × 780 |
| `watch-home.png`, `watch-player.png` | Apple Watch | 368 × 448 |

Bastano per una prima versione. Per schermi Retina a tutta larghezza vanno rifatti più grandi. Mancano immagini di equalizzatore, testi, widget, player in orizzontale e "Optimized".

**Video:** `scripts/record-demo.sh` registra sei clip dal simulatore (Home e album, player, Signal Path, temi, Wallpaper Studio, server e offline). Le mette in `demo-clips/`, con una versione a piena risoluzione per il sito in `demo-clips/full-size/`. Al momento la cartella non c'è: le clip vanno registrate.
