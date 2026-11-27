// Accento Zero – Inhalte (aus der Web-App übernommen)
// v: e = é chiusa, E = è aperta, o = ó chiusa, O = ò aperta

struct WordEO { let w: String; let v: String; let ipa: String; var note: String? = nil; var pair: String? = nil }
struct LexEntry: Identifiable { let id: String; let w: String; let def: String; let ex: String }
struct TextEntry: Identifiable { let id: String; let tema: String; let titolo: String; let testo: String }

enum Content {
    static let words: [WordEO] = [
        WordEO(w: "séra", v: "e", ipa: "ˈseːra"),
        WordEO(w: "véla", v: "e", ipa: "ˈveːla"),
        WordEO(w: "méla", v: "e", ipa: "ˈmeːla"),
        WordEO(w: "néro", v: "e", ipa: "ˈneːro"),
        WordEO(w: "vérde", v: "e", ipa: "ˈverde"),
        WordEO(w: "péra", v: "e", ipa: "ˈpeːra"),
        WordEO(w: "péso", v: "e", ipa: "ˈpeːso"),
        WordEO(w: "téla", v: "e", ipa: "ˈteːla"),
        WordEO(w: "réte", v: "e", ipa: "ˈreːte"),
        WordEO(w: "séte", v: "e", ipa: "ˈseːte"),
        WordEO(w: "pésca", v: "e", ipa: "ˈpeska", note: "il pescare", pair: "pèsca"),
        WordEO(w: "vénti", v: "e", ipa: "ˈventi", note: "il numero 20", pair: "vènti"),
        WordEO(w: "bène", v: "E", ipa: "ˈbɛːne"),
        WordEO(w: "fèsta", v: "E", ipa: "ˈfɛsta"),
        WordEO(w: "sètte", v: "E", ipa: "ˈsɛtte"),
        WordEO(w: "vènto", v: "E", ipa: "ˈvɛnto"),
        WordEO(w: "tèrra", v: "E", ipa: "ˈtɛrra"),
        WordEO(w: "bèllo", v: "E", ipa: "ˈbɛllo"),
        WordEO(w: "fèrro", v: "E", ipa: "ˈfɛrro"),
        WordEO(w: "sèdia", v: "E", ipa: "ˈsɛːdja"),
        WordEO(w: "èrba", v: "E", ipa: "ˈɛrba"),
        WordEO(w: "mèdico", v: "E", ipa: "ˈmɛːdiko"),
        WordEO(w: "pèsca", v: "E", ipa: "ˈpɛska", note: "il frutto", pair: "pésca"),
        WordEO(w: "vènti", v: "E", ipa: "ˈvɛnti", note: "i venti che soffiano", pair: "vénti"),
        WordEO(w: "sóle", v: "o", ipa: "ˈsoːle"),
        WordEO(w: "vóce", v: "o", ipa: "ˈvoːtʃe"),
        WordEO(w: "tórre", v: "o", ipa: "ˈtorre"),
        WordEO(w: "córsa", v: "o", ipa: "ˈkorsa"),
        WordEO(w: "fórno", v: "o", ipa: "ˈforno"),
        WordEO(w: "pónte", v: "o", ipa: "ˈponte"),
        WordEO(w: "sórdo", v: "o", ipa: "ˈsordo"),
        WordEO(w: "lóro", v: "o", ipa: "ˈloːro"),
        WordEO(w: "dópo", v: "o", ipa: "ˈdoːpo"),
        WordEO(w: "códa", v: "o", ipa: "ˈkoːda"),
        WordEO(w: "bótte", v: "o", ipa: "ˈbotte", note: "il barile", pair: "bòtte"),
        WordEO(w: "còsa", v: "O", ipa: "ˈkɔːsa"),
        WordEO(w: "pòrta", v: "O", ipa: "ˈpɔrta"),
        WordEO(w: "nòtte", v: "O", ipa: "ˈnɔtte"),
        WordEO(w: "ròsa", v: "O", ipa: "ˈrɔːza"),
        WordEO(w: "òro", v: "O", ipa: "ˈɔːro"),
        WordEO(w: "bòsco", v: "O", ipa: "ˈbɔsko"),
        WordEO(w: "mòrte", v: "O", ipa: "ˈmɔrte"),
        WordEO(w: "còrpo", v: "O", ipa: "ˈkɔrpo"),
        WordEO(w: "pòsto", v: "O", ipa: "ˈpɔsto"),
        WordEO(w: "fòrte", v: "O", ipa: "ˈfɔrte"),
        WordEO(w: "bòtte", v: "O", ipa: "ˈbɔtte", note: "i colpi", pair: "bótte")
    ]

    static let diag: [String] = ["bène", "séra", "còsa", "sóle", "fèsta", "néro", "pòrta", "vóce", "sètte", "véla", "nòtte", "tórre", "vènto", "vérde", "ròsa", "córsa", "tèrra", "méla", "òro", "fórno"]

    /// [scempia, doppia]
    static let doppie: [((String, String), (String, String))] = [
        (("fato", "ˈfaːto"), ("fatto", "ˈfatto")),
        (("casa", "ˈkaːsa"), ("cassa", "ˈkassa")),
        (("séte", "ˈseːte"), ("sètte", "ˈsɛtte")),
        (("papa", "ˈpaːpa"), ("pappa", "ˈpappa")),
        (("eco", "ˈɛːko"), ("ecco", "ˈɛkko")),
        (("tufo", "ˈtuːfo"), ("tuffo", "ˈtuffo")),
        (("copia", "ˈkɔːpja"), ("coppia", "ˈkoppja")),
        (("bruto", "ˈbruːto"), ("brutto", "ˈbrutto")),
        (("fata", "ˈfaːta"), ("fatta", "ˈfatta")),
        (("caro", "ˈkaːro"), ("carro", "ˈkarro")),
        (("pala", "ˈpaːla"), ("palla", "ˈpalla")),
        (("nono", "ˈnɔːno"), ("nonno", "ˈnɔnno")),
        (("rosa", "ˈrɔːza"), ("rossa", "ˈrossa")),
        (("capello", "kaˈpello"), ("cappello", "kapˈpɛllo"))
    ]

    /// (frase, ipa, raddoppia)
    static let radd: [(String, String, Bool)] = [
        ("a casa", "akˈkaːsa", true),
        ("la casa", "laˈkaːsa", false),
        ("da Roma", "darˈroːma", true),
        ("di Roma", "diˈroːma", false),
        ("tre cani", "trekˈkaːni", true),
        ("due cani", "dueˈkaːni", false),
        ("che fai?", "kefˈfaːi", true),
        ("lo fai?", "loˈfaːi", false),
        ("più sale", "pjusˈsaːle", true),
        ("mi sale", "miˈsaːle", false),
        ("è vero", "ɛvˈveːro", true),
        ("e poi", "epˈpɔːi", true),
        ("ho detto", "ɔdˈdetto", true),
        ("ti dico", "tiˈdiːko", false),
        ("ma come?", "makˈkoːme", true),
        ("se puoi", "sepˈpwɔːi", true)
    ]

    /// (parola, ipa, sorda, gruppo S/Z)
    static let sz: [(String, String, Bool, String)] = [
        ("casa", "ˈkaːsa", true, "S"),
        ("cosa", "ˈkɔːsa", true, "S"),
        ("così", "koˈsi", true, "S"),
        ("mese", "ˈmeːse", true, "S"),
        ("naso", "ˈnaːso", true, "S"),
        ("riso", "ˈriːso", true, "S"),
        ("rosa", "ˈrɔːza", false, "S"),
        ("viso", "ˈviːzo", false, "S"),
        ("uso", "ˈuːzo", false, "S"),
        ("esame", "eˈzaːme", false, "S"),
        ("musica", "ˈmuːzika", false, "S"),
        ("isola", "ˈiːzola", false, "S"),
        ("pazzo", "ˈpattso", true, "Z"),
        ("pizza", "ˈpittsa", true, "Z"),
        ("piazza", "ˈpjattsa", true, "Z"),
        ("azione", "atˈtsjoːne", true, "Z"),
        ("nazione", "natˈtsjoːne", true, "Z"),
        ("mezzo", "ˈmɛddzo", false, "Z"),
        ("azzurro", "adˈdzurro", false, "Z"),
        ("gazza", "ˈɡaddza", false, "Z"),
        ("ozono", "odˈdzɔːno", false, "Z"),
        ("razzo", "ˈraddzo", false, "Z")
    ]

    static let ptk: [(String, String)] = [
        ("pane", "ˈpaːne"),
        ("pasta", "ˈpasta"),
        ("porta", "ˈpɔrta"),
        ("pace", "ˈpaːtʃe"),
        ("tavolo", "ˈtaːvolo"),
        ("tanto", "ˈtanto"),
        ("torta", "ˈtorta"),
        ("tempo", "ˈtɛmpo"),
        ("cane", "ˈkaːne"),
        ("carta", "ˈkarta"),
        ("conto", "ˈkonto"),
        ("caldo", "ˈkaldo")
    ]

    static let lessico: [LexEntry] = [
        LexEntry(id: "l1", w: "sprezzatura", def: "Eleganza disinvolta che nasconde lo sforzo.", ex: "Parlava tre lingue con una sprezzatura invidiabile."),
        LexEntry(id: "l2", w: "a bizzeffe", def: "In grandissima quantità.", ex: "Al mercatino c’erano vinili a bizzeffe."),
        LexEntry(id: "l3", w: "fare le ore piccole", def: "Restare svegli fino a tarda notte.", ex: "Abbiamo fatto le ore piccole a guardare la serie."),
        LexEntry(id: "l4", w: "un tuffo nel passato", def: "Rivivere all’improvviso ricordi di un tempo.", ex: "Riascoltare quel disco è stato un tuffo nel passato."),
        LexEntry(id: "l5", w: "fruscio", def: "Rumore leggero e continuo, come di foglie o di un disco.", ex: "Mi piace il fruscio della puntina sul vinile."),
        LexEntry(id: "l6", w: "sbiadito", def: "Che ha perso colore o intensità.", ex: "Una foto sbiadita dagli anni Ottanta."),
        LexEntry(id: "l7", w: "prendere un abbaglio", def: "Sbagliarsi in modo evidente, fraintendere.", ex: "Sul risultato della partita ho preso un abbaglio."),
        LexEntry(id: "l8", w: "tirare in ballo", def: "Coinvolgere qualcuno o qualcosa in un discorso.", ex: "Perché tiri in ballo sempre la stessa storia?"),
        LexEntry(id: "l9", w: "a tutto tondo", def: "Completo, sotto ogni aspetto.", ex: "È un’artista a tutto tondo: canta, scrive e dipinge."),
        LexEntry(id: "l10", w: "spiazzare", def: "Sorprendere qualcuno lasciandolo senza risposta.", ex: "La sua domanda mi ha spiazzato."),
        LexEntry(id: "l11", w: "mettere i puntini sulle i", def: "Precisare ogni dettaglio, chiarire senza ambiguità.", ex: "Prima di firmare, mettiamo i puntini sulle i."),
        LexEntry(id: "l12", w: "darsi una mossa", def: "Sbrigarsi, muoversi.", ex: "Diamoci una mossa, il film comincia tra dieci minuti."),
        LexEntry(id: "l13", w: "farla franca", def: "Evitare le conseguenze di un errore o di una colpa.", ex: "Pensava di farla franca, ma l’arbitro ha visto tutto."),
        LexEntry(id: "l14", w: "una manciata di", def: "Un piccolo numero, pochi.", ex: "Il concerto è sold out: restano una manciata di biglietti."),
        LexEntry(id: "l15", w: "restare di sasso", def: "Rimanere immobili per lo stupore.", ex: "Quando ha annunciato il ritiro, siamo rimasti di sasso."),
        LexEntry(id: "l16", w: "stravolgere", def: "Cambiare profondamente, spesso in modo inatteso.", ex: "Lo streaming ha stravolto il modo di ascoltare musica."),
        LexEntry(id: "l17", w: "cavalcare l’onda", def: "Approfittare di un momento favorevole o di una moda.", ex: "Molti marchi cavalcano l’onda del vintage."),
        LexEntry(id: "l18", w: "a ruota libera", def: "Senza freni, liberamente.", ex: "Nell’intervista ha parlato a ruota libera."),
        LexEntry(id: "l19", w: "sfornare", def: "Produrre in quantità e con regolarità.", ex: "Quella band sforna un album ogni anno."),
        LexEntry(id: "l20", w: "il rovescio della medaglia", def: "L’aspetto negativo di una situazione positiva.", ex: "Il successo è bello, ma il rovescio della medaglia è la pressione."),
        LexEntry(id: "l21", w: "campare di rendita", def: "Vivere dei successi passati senza nuovi sforzi.", ex: "Dopo il primo disco ha campato di rendita per anni."),
        LexEntry(id: "l22", w: "zeppo", def: "Pienissimo.", ex: "Lo stadio era zeppo già due ore prima."),
        LexEntry(id: "l23", w: "fare il punto", def: "Riassumere la situazione per decidere i passi successivi.", ex: "Facciamo il punto prima della riunione."),
        LexEntry(id: "l24", w: "andare a ruba", def: "Vendersi rapidamente, essere molto richiesto.", ex: "I biglietti sono andati a ruba in pochi minuti."),
        LexEntry(id: "l25", w: "tenere banco", def: "Essere al centro dell’attenzione in una conversazione.", ex: "A cena ha tenuto banco con i suoi aneddoti."),
        LexEntry(id: "l26", w: "smorzare", def: "Attenuare, rendere meno intenso.", ex: "Ha fatto una battuta per smorzare la tensione."),
        LexEntry(id: "l27", w: "scansare", def: "Evitare, spostarsi per non essere colpiti.", ex: "Ha scansato la domanda con un sorriso."),
        LexEntry(id: "l28", w: "a stretto giro", def: "In tempi molto brevi.", ex: "Le faremo sapere a stretto giro."),
        LexEntry(id: "l29", w: "essere sulla cresta dell’onda", def: "Essere al massimo del successo.", ex: "Quel regista è sulla cresta dell’onda."),
        LexEntry(id: "l30", w: "svignarsela", def: "Andarsene di nascosto, alla chetichella.", ex: "A metà festa se l’è svignata."),
        LexEntry(id: "l31", w: "alla chetichella", def: "Di nascosto, senza farsi notare.", ex: "È uscito alla chetichella prima dei titoli di coda."),
        LexEntry(id: "l32", w: "spopolare", def: "Avere enorme successo tra il pubblico.", ex: "Quel balletto spopola sui social."),
        LexEntry(id: "l33", w: "mettere a fuoco", def: "Capire con chiarezza, inquadrare un problema.", ex: "Ho finalmente messo a fuoco cosa non funziona."),
        LexEntry(id: "l34", w: "fare spallucce", def: "Mostrare indifferenza.", ex: "Alle critiche ha risposto facendo spallucce."),
        LexEntry(id: "l35", w: "gettare acqua sul fuoco", def: "Calmare una situazione tesa.", ex: "L’allenatore ha cercato di gettare acqua sul fuoco."),
        LexEntry(id: "l36", w: "di punto in bianco", def: "All’improvviso, senza preavviso.", ex: "Di punto in bianco ha deciso di trasferirsi a Lisbona."),
        LexEntry(id: "l37", w: "avere la meglio", def: "Vincere, prevalere.", ex: "Alla fine ha avuto la meglio la squadra di casa."),
        LexEntry(id: "l38", w: "trapelare", def: "Diventare noto nonostante il segreto.", ex: "Sono trapelate alcune scene del nuovo film."),
        LexEntry(id: "l39", w: "col senno di poi", def: "Giudicando dopo, conoscendo già come è andata.", ex: "Col senno di poi, avremmo dovuto partire prima."),
        LexEntry(id: "l40", w: "fare tesoro di", def: "Conservare e sfruttare un’esperienza o un consiglio.", ex: "Farò tesoro dei tuoi suggerimenti.")
    ]

    static let testi: [TextEntry] = [
        TextEntry(id: "t1", tema: "Pop & Cultura", titolo: "Il ritorno dei vinili", testo: "Ieri sera ho ritrovato in cantina una vecchia cassa di vinili. È stato un tuffo nel passato: copertine sbiadite, dischi graffiati e quel fruscio che oggi torna di moda. Nei negozi di musica i vinili vanno a ruba, e molti artisti ne sfornano edizioni speciali. Col senno di poi, avrei dovuto tenerne di più."),
        TextEntry(id: "t2", tema: "Serie TV", titolo: "Una notte davanti allo schermo", testo: "Avevo promesso a me stesso un solo episodio. Poi, di punto in bianco, erano le due di notte e avevo fatto le ore piccole. Il finale mi ha spiazzato: nessuno si aspettava quella svolta. Il rovescio della medaglia? La mattina dopo, in riunione, facevo fatica a mettere a fuoco anche le cose più semplici."),
        TextEntry(id: "t3", tema: "Sport", titolo: "Lo stadio pieno", testo: "Lo stadio era zeppo già due ore prima del fischio d’inizio. Per tutto il primo tempo gli ospiti hanno tenuto palla, ma alla fine ha avuto la meglio la squadra di casa. In conferenza stampa l’allenatore ha cercato di gettare acqua sul fuoco: la stagione è lunga, e campare di rendita non è un’opzione."),
        TextEntry(id: "t4", tema: "Tecnologia", titolo: "Il telefono che sa tutto", testo: "Lo smartphone ha stravolto le nostre giornate. Ci sveglia, ci guida, ci ricorda le cose e ci tiene informati a ruota libera. Eppure, ogni tanto, vale la pena spegnerlo. Una manciata di ore senza notifiche basta per accorgersi di quanto tempo passiamo a scorrere lo schermo senza un vero motivo."),
        TextEntry(id: "t5", tema: "Cibo", titolo: "La pizza perfetta", testo: "Sulla pizza perfetta si discute da sempre. C’è chi la vuole alta e soffice, chi sottile e croccante. Al ristorante sotto casa ne sfornano centinaia ogni sera, e il sabato il locale è zeppo. Il segreto, dicono, è un impasto che riposa a lungo. Il resto lo fanno un forno caldissimo e un po’ di sprezzatura."),
        TextEntry(id: "t6", tema: "Viaggi", titolo: "Partire all’improvviso", testo: "Di punto in bianco, una mia amica ha deciso di trasferirsi al mare. Ha lasciato il lavoro, ha venduto la macchina e se l’è svignata verso sud. All’inizio tutti hanno fatto spallucce, convinti che sarebbe tornata a stretto giro. Invece oggi apre un piccolo bar sulla spiaggia, e d’estate i tavoli vanno a ruba."),
        TextEntry(id: "t7", tema: "Musica", titolo: "Il tormentone dell’estate", testo: "Ogni estate ha il suo tormentone. Quest’anno una canzone semplicissima spopola sui social: un ritornello, quattro accordi e un balletto che tutti provano a imitare. Gli esperti fanno spallucce, ma i numeri parlano chiaro. Molti artisti cavalcano l’onda, e c’è chi è passato in poche settimane dall’anonimato alla cresta dell’onda."),
        TextEntry(id: "t8", tema: "Cinema", titolo: "Scene segrete", testo: "A pochi mesi dall’uscita sono trapelate alcune scene del nuovo film di fantascienza. La produzione ha provato a smorzare la polemica, ma i fan hanno già tirato in ballo ogni possibile teoria. Il regista, da parte sua, ha scansato le domande con un sorriso: preferisce che il pubblico arrivi in sala senza sapere nulla."),
        TextEntry(id: "t9", tema: "Vita quotidiana", titolo: "La riunione del lunedì", testo: "Il lunedì mattina, in ufficio, si fa il punto della settimana. C’è sempre un collega che tiene banco con i suoi aneddoti e uno che cerca di uscire alla chetichella prima della fine. Alla fine, però, conviene mettere i puntini sulle i: chi fa cosa, entro quando e con quali priorità."),
        TextEntry(id: "t10", tema: "Ambiente", titolo: "Una città più verde", testo: "Sempre più città trasformano piazze di cemento in piccoli parchi. Gli alberi smorzano il caldo d’estate e rendono le strade più vivibili. Il rovescio della medaglia sono i costi di manutenzione, che qualcuno tira in ballo a ogni consiglio comunale. Ma chi ci ha provato ne ha fatto tesoro, e indietro non torna."),
        TextEntry(id: "t11", tema: "Moda", titolo: "Il fascino del vintage", testo: "Nei mercatini dell’usato si trovano giacche e borse a bizzeffe. Il vintage spopola tra i più giovani, che cercano capi unici e sostenibili. Anche i grandi marchi cavalcano l’onda e ripropongono modelli di quarant’anni fa. Chi ha conservato i vestiti dei genitori, oggi, ha un piccolo tesoro nell’armadio."),
        TextEntry(id: "t12", tema: "Libri", titolo: "Leggere di nuovo", testo: "Per anni ho letto solo notizie al telefono. Poi, quasi per caso, ho ripreso in mano un romanzo. Le prime pagine sono state faticose, ma dopo qualche sera sono rimasto di sasso: avevo dimenticato quanto una storia possa assorbire. Ora tengo sempre un libro nello zaino, e ne faccio tesoro nei viaggi in treno.")
    ]

    /// Flektierte Formen in den Texten
    static let forms: [String: [String]] = [
        "l3": ["fatto le ore piccole"],
        "l6": ["sbiadite"],
        "l8": ["tirato in ballo", "tira in ballo"],
        "l10": ["spiazzato"],
        "l15": ["rimasto di sasso"],
        "l16": ["stravolto"],
        "l17": ["cavalcano l’onda"],
        "l19": ["sfornano"],
        "l23": ["fa il punto"],
        "l24": ["vanno a ruba"],
        "l25": ["tiene banco"],
        "l26": ["smorzano"],
        "l27": ["scansato"],
        "l29": ["cresta dell’onda"],
        "l30": ["se l’è svignata"],
        "l32": ["spopola"],
        "l34": ["fatto spallucce", "fanno spallucce"],
        "l37": ["avuto la meglio"],
        "l38": ["trapelate"],
        "l40": ["fatto tesoro", "faccio tesoro"]
    ]
}
