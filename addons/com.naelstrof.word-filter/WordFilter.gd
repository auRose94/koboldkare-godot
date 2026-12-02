extends RefCounted
class_name WordFilter

const TRIGRAMS: Dictionary = {
	"ati": true, "tio": true, "nes": true, "ter": true, "ica": true, "non": true, "ent": true, "all": true, "per": true, "eri": true, "abl": true, "tin": true, "ver": true, "ali": true, "pre": true, "ant": true, "tra": true, "ate": true, "con": true, "sti": true,
	"nte": true, "tri": true, "rat": true, "lin": true, "pro": true, "oni": true, "ion": true, "nti": true, "ing": true, "ist": true, "lat": true, "ene": true, "lit": true, "tic": true, "ste": true, "ari": true, "iti": true, "ove": true, "res": true, "cal": true,
	"the": true, "nde": true, "rin": true, "men": true, "era": true, "str": true, "ine": true, "ran": true, "dis": true, "int": true, "gra": true, "ili": true, "ona": true, "mat": true, "olo": true, "ato": true, "oph": true, "ere": true, "tro": true, "tiv": true,
	"ero": true, "ast": true, "ect": true, "log": true, "pho": true, "ani": true, "chi": true, "der": true, "ina": true, "tor": true, "und": true, "min": true, "sta": true, "ori": true, "nat": true, "cti": true, "emi": true, "her": true, "ula": true, "cat": true,
	"est": true, "rop": true, "ell": true, "met": true, "nis": true, "lis": true, "ous": true, "par": true, "for": true, "che": true, "rac": true, "phi": true, "mis": true, "rap": true, "ill": true, "rea": true, "les": true, "ele": true, "ost": true, "rec": true,
	"sto": true, "cha": true, "eli": true, "and": true, "com": true, "ini": true, "ers": true, "ric": true, "lli": true, "ome": true, "ris": true, "len": true, "oli": true, "ria": true, "unc": true, "car": true, "sub": true, "tat": true, "anc": true, "nta": true,
	"mon": true, "rou": true, "one": true, "ess": true, "gen": true, "cul": true, "ace": true, "erm": true, "lan": true, "enc": true, "man": true, "ive": true, "pha": true, "ten": true, "eti": true, "tom": true, "eni": true, "oma": true, "ici": true, "rit": true,
	"pla": true, "ete": true, "aph": true, "ros": true, "ngl": true, "out": true, "ida": true, "nin": true, "art": true, "ont": true, "tur": true, "ara": true, "act": true, "ssi": true, "rom": true, "sin": true, "uns": true, "cho": true, "end": true, "ndi": true,
	"ble": true, "etr": true, "osi": true, "lle": true, "ogi": true, "shi": true, "ang": true, "tho": true, "ono": true, "nit": true, "bil": true, "nco": true, "hor": true, "ize": true, "ath": true, "oto": true, "ita": true, "din": true, "cro": true, "ide": true,
	"ntr": true, "ret": true, "ons": true, "ort": true, "tan": true, "ora": true, "sup": true, "cor": true, "tal": true, "ach": true, "ise": true, "rie": true, "hal": true, "rot": true, "den": true, "erc": true, "ogr": true, "unt": true, "uri": true, "ron": true,
	"cen": true, "ore": true, "har": true, "lla": true, "liz": true, "idi": true, "pol": true, "hin": true, "qui": true, "omi": true, "ven": true, "sco": true, "ass": true, "tis": true, "roc": true, "dia": true, "eno": true, "ren": true, "col": true, "iat": true,
	"ala": true, "sem": true, "ino": true, "ind": true, "las": true, "iou": true, "pos": true, "esi": true, "lic": true, "hro": true, "tab": true, "arc": true, "lar": true, "bra": true, "por": true, "tte": true, "rti": true, "inc": true, "abi": true, "ami": true,
	"sse": true, "kin": true, "mer": true, "thi": true, "upe": true, "edi": true, "ale": true, "onc": true, "ard": true, "ish": true, "pin": true, "mic": true, "tar": true, "spe": true, "ton": true, "eme": true, "ond": true, "red": true, "hea": true, "nch": true,
	"oun": true, "ens": true, "han": true, "ifi": true, "rep": true, "ber": true, "nal": true, "ana": true, "ert": true, "she": true, "ema": true, "eta": true, "llo": true, "mor": true, "nge": true, "pat": true, "vel": true, "uni": true, "phy": true, "nth": true,
	"tel": true, "eco": true, "ura": true, "dro": true, "err": true, "sio": true, "pen": true, "ial": true, "hyp": true, "can": true, "ple": true, "tre": true, "nce": true, "fer": true, "oti": true, "isi": true, "ear": true, "cra": true, "ite": true, "lac": true,
	"cto": true, "mar": true, "imp": true, "adi": true, "omo": true, "oth": true, "ner": true, "lik": true, "ain": true, "isc": true, "cop": true, "rio": true, "oge": true, "ser": true, "lec": true, "thr": true, "tie": true, "qua": true, "nic": true, "rch": true,
	"emo": true, "hol": true, "cer": true, "ral": true, "ram": true, "wor": true, "sit": true, "rma": true, "ame": true, "eat": true, "cou": true, "nsi": true, "ree": true, "sne": true, "ian": true, "phe": true, "dic": true, "ico": true, "oro": true, "ack": true,
	"ure": true, "pti": true, "niz": true, "unp": true, "ans": true, "app": true, "iza": true, "ole": true, "aci": true, "hem": true, "rad": true, "zin": true, "spi": true, "ust": true, "rem": true, "ern": true, "rid": true, "cin": true, "tit": true, "rab": true,
	"igh": true, "dec": true, "ult": true, "oly": true, "pri": true, "sen": true, "odi": true, "nar": true, "alo": true, "hil": true, "gin": true, "pan": true, "opi": true, "ler": true, "epi": true, "nia": true, "una": true, "oll": true, "cre": true, "omp": true,
	"och": true, "ano": true, "att": true, "hon": true, "ett": true, "eph": true, "ela": true, "asi": true, "cri": true, "til": true, "ola": true, "lou": true, "spo": true, "iss": true, "opo": true, "ins": true, "tia": true, "are": true, "ena": true, "des": true,
	"oca": true, "mit": true, "uti": true, "top": true, "rol": true, "rre": true, "bar": true, "ith": true, "rog": true, "rel": true, "pal": true, "ibl": true, "lor": true, "lia": true, "ade": true, "ies": true, "ane": true, "arr": true, "nst": true, "usl": true,
	"lea": true, "iso": true, "sha": true, "riz": true, "nto": true, "scr": true, "eth": true, "hen": true, "age": true, "roo": true, "cke": true, "our": true, "eou": true, "nom": true, "isa": true, "los": true, "ras": true, "cia": true, "chr": true, "ong": true,
	"fic": true, "sca": true, "net": true, "atr": true, "cla": true, "bro": true, "rte": true, "rmi": true, "ger": true, "nci": true, "war": true, "amp": true, "mal": true, "erp": true, "rai": true, "erl": true, "ime": true, "ata": true, "dne": true, "nou": true,
	"rdi": true, "que": true, "esc": true, "mel": true, "zat": true, "tru": true, "ote": true, "nre": true, "nne": true, "ick": true, "orm": true, "tha": true, "sur": true, "his": true, "rri": true, "ept": true, "nse": true, "icu": true, "cep": true, "ead": true,
	"ose": true, "ich": true, "loc": true, "rag": true, "cur": true, "ann": true, "eve": true, "lie": true, "nos": true, "bri": true, "acc": true, "ref": true, "aut": true, "sol": true, "gat": true, "une": true, "ode": true, "win": true, "unr": true, "rth": true,
	"erv": true, "ama": true, "gis": true, "izi": true, "mul": true, "osp": true, "let": true, "hel": true, "som": true, "lam": true, "tol": true, "odo": true, "ien": true, "ope": true, "ivi": true, "ull": true, "tle": true, "ave": true, "sat": true, "tch": true,
	"cit": true, "ede": true, "ito": true, "eas": true, "usn": true, "lab": true, "cle": true, "ice": true, "ile": true, "imi": true, "hyd": true, "elo": true, "lig": true, "sal": true, "sce": true, "oce": true, "ght": true, "ppe": true, "bal": true, "pli": true,
	"tim": true, "dra": true, "orp": true, "nda": true, "ntl": true, "nsu": true, "dit": true, "dem": true, "oco": true, "cel": true, "eci": true, "ima": true, "bac": true, "agi": true, "mpe": true, "sul": true, "ndo": true, "ngi": true, "aro": true, "uto": true,
	"osc": true, "mou": true, "opa": true, "dio": true, "erb": true, "orr": true, "erg": true, "spa": true, "sch": true, "ock": true, "cea": true, "emp": true, "ila": true, "hot": true, "neu": true, "toc": true, "siv": true, "amb": true, "rse": true, "pic": true,
	"aco": true, "icr": true, "itt": true, "oss": true, "gic": true, "rei": true, "san": true, "gal": true, "lio": true, "rif": true, "ful": true, "inf": true, "apo": true, "obi": true, "ein": true, "mac": true, "cap": true, "uli": true, "nan": true, "tif": true,
	"nab": true, "reg": true, "edl": true, "ake": true, "ydr": true, "rim": true, "rig": true, "uro": true, "del": true, "mil": true, "eca": true, "use": true, "ndr": true, "fla": true, "yst": true, "tti": true, "tac": true, "usi": true, "mme": true, "pit": true,
	"ype": true, "ext": true, "ifo": true, "vin": true, "son": true, "nac": true, "fie": true, "ker": true, "erf": true, "pec": true, "het": true, "bla": true, "squ": true, "ega": true, "lop": true, "ung": true, "sel": true, "eto": true, "onf": true, "eur": true,
	"edn": true, "sho": true, "mas": true, "bli": true, "bel": true, "iol": true, "sci": true, "pse": true, "hou": true, "omm": true, "rev": true, "ril": true, "rip": true, "atu": true, "hom": true, "ord": true, "pul": true, "unf": true, "ota": true, "lne": true,
	"lot": true, "acr": true, "arb": true, "itu": true, "lti": true, "tos": true, "gon": true, "sor": true, "nop": true, "gre": true, "bul": true, "ilo": true, "oid": true, "tem": true, "eud": true, "mpl": true, "ech": true, "ban": true, "bat": true, "vis": true,
	"don": true, "nni": true, "ire": true, "pon": true, "yin": true, "exp": true, "not": true, "gan": true, "amm": true, "rni": true, "dri": true, "hoo": true, "isp": true, "cis": true, "tai": true, "duc": true, "ngu": true, "cos": true, "coc": true, "cte": true,
	"pte": true, "sil": true, "rmo": true, "bit": true, "ign": true, "glo": true, "hic": true, "fis": true, "orn": true, "lim": true, "erd": true, "ese": true, "umb": true, "cli": true, "low": true, "tiz": true, "equ": true, "hyl": true, "amo": true, "avi": true,
	"fra": true, "emb": true, "lem": true, "dle": true, "clo": true, "seu": true, "lum": true, "otr": true, "eso": true, "sma": true, "rod": true, "pra": true, "ail": true, "nor": true, "owe": true, "rus": true, "ute": true, "cas": true, "lon": true, "sph": true,
	"rme": true, "cta": true, "dat": true, "mes": true, "unb": true, "sid": true, "ash": true, "val": true, "flo": true, "fin": true, "gne": true, "cid": true, "mot": true, "opl": true, "ctr": true, "ict": true, "arm": true, "iri": true, "bre": true, "mid": true,
	"ife": true, "syn": true, "pis": true, "udo": true, "rna": true, "gar": true, "eal": true, "mph": true, "rob": true, "unm": true, "rco": true, "npr": true, "tou": true, "bin": true, "pet": true, "scu": true, "bor": true, "arg": true, "leg": true, "bur": true,
	"noc": true, "ssa": true, "ors": true, "mpa": true, "hos": true, "epr": true, "itr": true, "stu": true, "oin": true, "uin": true, "lut": true, "aca": true, "lif": true, "rcu": true, "ulo": true, "iva": true, "ase": true, "rib": true, "ypo": true, "ben": true,
	"sec": true, "ago": true, "evi": true, "ibi": true, "tog": true, "rde": true, "reb": true, "ape": true, "rne": true, "ott": true, "vit": true, "rra": true, "epa": true, "rli": true, "nif": true, "tes": true, "plo": true, "esp": true, "ysi": true, "alt": true,
	"gle": true, "ism": true, "eac": true, "agg": true, "utt": true, "bas": true, "ffe": true, "sar": true, "llu": true, "sso": true, "cio": true, "ecu": true, "abo": true, "opt": true, "pas": true, "rsi": true, "ual": true, "asc": true, "aff": true, "rph": true,
	"reo": true, "thy": true, "olu": true, "air": true, "uct": true, "oot": true, "bol": true, "mag": true, "vol": true, "umi": true, "mol": true, "ceo": true, "lag": true, "pto": true, "pot": true, "rge": true, "ipp": true, "flu": true, "pel": true, "enn": true,
	"ier": true, "roi": true, "nve": true, "onv": true, "rav": true, "bio": true, "nol": true, "lid": true, "def": true, "ted": true, "onp": true, "ctu": true, "api": true, "tea": true, "iga": true, "gro": true, "ffi": true, "hag": true, "dep": true, "nel": true,
	"sic": true, "udi": true, "chl": true, "nso": true, "nca": true, "rro": true, "cie": true, "nam": true, "row": true, "hop": true, "mpo": true, "woo": true, "sop": true, "iac": true, "lep": true, "ars": true, "hie": true, "tag": true, "eab": true, "wee": true,
	"oso": true, "pod": true, "alc": true, "tid": true, "typ": true, "fle": true, "tyl": true, "pir": true, "med": true, "dan": true, "nem": true, "hys": true, "nap": true, "inn": true, "ndu": true, "pie": true, "hit": true, "nsa": true, "ham": true, "ige": true,
	"vat": true, "wis": true, "tas": true, "rsh": true, "ece": true, "oxi": true, "die": true, "rta": true, "gge": true, "pil": true, "roa": true, "hes": true, "nsp": true, "sab": true, "dea": true, "tam": true, "sib": true, "arl": true, "ido": true, "aur": true,
	"mos": true, "nex": true, "mak": true, "ume": true, "pac": true, "hab": true, "rbo": true, "rgi": true, "uat": true, "lus": true, "cum": true, "aki": true, "cot": true, "pur": true, "mbe": true, "lip": true, "ood": true, "fac": true, "whi": true, "uta": true,
	"ych": true, "ink": true, "oga": true, "nio": true, "ylo": true, "bon": true, "bea": true, "ped": true, "smo": true, "imm": true, "ank": true, "tot": true, "gas": true, "gui": true, "rer": true, "irr": true, "osa": true, "nen": true, "nas": true, "soc": true,
	"van": true, "tet": true, "ira": true, "epe": true, "nec": true, "rov": true, "sig": true, "mbr": true, "aga": true, "phr": true, "yli": true, "gri": true, "tua": true, "uff": true, "ebr": true, "gna": true, "efi": true, "sia": true, "cam": true, "old": true,
	"urr": true, "ocy": true, "ski": true, "ocr": true, "gam": true, "riv": true, "lde": true, "nea": true, "uma": true, "dor": true, "urn": true, "ugh": true, "lph": true, "ado": true, "tig": true, "mmi": true, "alm": true, "hri": true, "pyr": true, "dom": true,
	"nog": true, "een": true, "cru": true, "omb": true, "arp": true, "tip": true, "ipe": true, "rbi": true, "tec": true, "oci": true, "nim": true, "nid": true, "cet": true, "iph": true, "uit": true, "oba": true, "yll": true, "leu": true, "coa": true, "bou": true,
	"rce": true, "hia": true, "hth": true, "hip": true, "mma": true, "efu": true, "gul": true, "hum": true, "rga": true, "ecr": true, "ruc": true, "geo": true, "opp": true, "loo": true, "uis": true, "lom": true, "gli": true, "cut": true, "ulp": true, "iot": true,
	"rle": true, "aba": true, "iab": true, "add": true, "ada": true, "uth": true, "mbo": true, "rba": true, "hyt": true, "tap": true, "sla": true, "nfe": true, "ipa": true, "eol": true, "onr": true, "tib": true, "iar": true, "nsh": true, "mod": true, "rum": true,
	"hee": true, "erw": true, "eis": true, "arn": true, "eva": true, "pop": true, "epo": true, "tne": true, "urg": true, "inu": true, "onn": true, "tli": true, "aln": true, "lad": true, "pea": true, "gla": true, "uck": true, "ckl": true, "yro": true, "gel": true,
	"sth": true, "fil": true, "agr": true, "hob": true, "hlo": true, "sac": true, "lys": true, "ean": true, "bes": true, "lai": true, "ump": true, "ios": true, "atc": true, "smi": true, "spr": true, "cki": true, "loi": true, "hio": true, "ppi": true, "exc": true,
	"cil": true, "irc": true, "esh": true, "cir": true, "tee": true, "apa": true, "oct": true, "dul": true, "abb": true, "mpr": true, "ois": true, "acu": true, "ngr": true, "igi": true, "sim": true, "ovi": true, "psi": true, "nli": true, "nfo": true, "eng": true,
	"uar": true, "alu": true, "nct": true, "ces": true, "nie": true, "iro": true, "imo": true, "rst": true, "blo": true, "bus": true, "spl": true, "doc": true, "cab": true, "unh": true, "occ": true, "neo": true, "fre": true, "adr": true, "orc": true, "ava": true,
	"riu": true, "mbl": true, "axi": true, "egr": true, "has": true, "nfi": true, "sea": true, "nna": true, "uch": true, "egi": true, "noi": true, "agn": true, "rrh": true, "yto": true, "org": true, "ule": true, "cip": true, "oar": true, "rpo": true, "iop": true,
	"dol": true, "nad": true, "eop": true, "sli": true, "dar": true, "mus": true, "unn": true, "boo": true, "toi": true, "leo": true, "but": true, "nke": true, "unl": true, "chu": true, "sep": true, "ipl": true, "vic": true, "inv": true, "exa": true, "nga": true,
	"fri": true, "plu": true, "eed": true, "mmo": true, "hir": true, "oug": true, "div": true, "mbi": true, "ark": true, "nsc": true, "hat": true, "coe": true, "lte": true, "ool": true, "nme": true, "boa": true, "dge": true, "apt": true, "git": true, "ubs": true,
	"eda": true, "yri": true, "ibr": true, "exi": true, "yth": true, "tta": true, "rvi": true, "mun": true, "dre": true, "ary": true, "cyt": true, "fro": true, "ush": true, "obl": true, "dip": true, "mba": true, "ocu": true, "edu": true, "lib": true, "ncr": true,
	"ibe": true, "lob": true, "uss": true, "var": true, "rar": true, "asp": true, "cus": true, "rso": true, "ncu": true, "dif": true, "aus": true, "ymp": true, "iff": true, "cry": true, "rve": true, "edo": true, "ddl": true, "imb": true, "rci": true, "det": true,
	"sis": true, "fol": true, "ncl": true, "syc": true, "hra": true, "yph": true, "dac": true, "hae": true, "run": true, "reh": true, "own": true, "psy": true, "ntu": true, "xtr": true, "gua": true, "mie": true, "lau": true, "mia": true, "ebo": true, "nag": true,
	"tul": true, "ubi": true, "rof": true, "uen": true, "uci": true, "ngo": true, "urs": true, "enu": true, "rhe": true, "heo": true, "ndl": true, "pou": true, "ias": true, "chy": true, "abe": true, "vil": true, "efe": true, "rsa": true, "iqu": true, "nqu": true,
	"gni": true, "dow": true, "poi": true, "ook": true, "ehe": true, "oke": true, "hec": true, "ipo": true, "dab": true, "pid": true, "evo": true, "hed": true, "kle": true, "raf": true, "oon": true, "ske": true, "ube": true, "nvi": true, "unw": true, "yla": true,
	"ttl": true, "aly": true, "hur": true, "ggi": true, "lap": true, "bst": true, "umm": true, "eep": true, "hre": true, "ves": true, "gno": true, "eck": true, "stl": true, "nfl": true, "fec": true, "ewa": true, "hap": true, "luc": true, "ebe": true, "rca": true,
	"oty": true, "eut": true, "dde": true, "opr": true, "ork": true, "ppr": true, "dal": true, "gor": true, "gio": true, "wel": true, "dli": true, "mpi": true, "rew": true, "oxy": true, "lav": true, "uno": true, "nno": true, "yan": true, "uil": true, "oda": true,
	"upp": true, "fli": true, "off": true, "fus": true, "bir": true, "ais": true, "igr": true, "yna": true, "lve": true, "coi": true, "rpe": true, "esu": true, "edr": true, "bbe": true, "dev": true, "orb": true, "aul": true, "via": true, "mea": true, "dou": true,
	"ngn": true, "thu": true, "anu": true, "teo": true, "pun": true, "ege": true, "sym": true, "nob": true, "wit": true, "tub": true, "oat": true, "lod": true, "eer": true, "wat": true, "ges": true, "mop": true, "dig": true, "gie": true, "ycl": true, "lyc": true,
	"nma": true, "alg": true, "iet": true, "aun": true, "aer": true, "cac": true, "rha": true, "ecl": true, "fur": true, "sau": true, "urb": true, "eig": true, "ery": true, "utr": true, "set": true, "hne": true, "led": true, "ppo": true, "hte": true, "npe": true,
	"bed": true, "pht": true, "ket": true, "nle": true, "ova": true, "cyc": true, "eba": true, "iom": true, "mog": true, "ipi": true, "sum": true, "wea": true, "hog": true, "cau": true, "eru": true, "tun": true, "tto": true, "rva": true, "nod": true, "bis": true,
	"rda": true, "ssu": true, "clu": true, "nig": true, "cog": true, "eel": true, "yti": true, "omy": true, "nul": true, "cif": true, "aso": true, "fir": true, "nfr": true, "ror": true, "igo": true, "far": true, "aft": true, "uts": true, "ccu": true, "lyp": true,
	"rho": true, "erh": true, "ubl": true, "nfa": true, "dos": true, "rpr": true, "hle": true, "rbe": true, "swa": true, "put": true, "lei": true, "sme": true, "lun": true, "mai": true, "avo": true, "dam": true, "hod": true, "cco": true, "ogn": true, "ubb": true,
	"shl": true, "ipt": true, "sou": true, "ogl": true, "onl": true, "zoo": true, "efo": true, "ppl": true, "twi": true, "cad": true, "sie": true, "dil": true, "usc": true, "leb": true, "itc": true, "alk": true, "hid": true, "ude": true, "ony": true, "lee": true,
	"hei": true, "eam": true, "diu": true, "lay": true, "onm": true, "mut": true, "nep": true, "gea": true, "gma": true, "foo": true, "bet": true, "tir": true, "ddi": true, "mpt": true, "gue": true, "ken": true, "bbl": true, "eak": true, "ltr": true, "asa": true,
	"ops": true, "wer": true, "sle": true, "dop": true, "yle": true, "hym": true, "hai": true, "lur": true, "rtu": true, "nha": true, "idd": true, "whe": true, "bot": true, "cci": true, "lyt": true, "yco": true, "hoc": true, "npa": true, "eet": true, "mmu": true,
	"moc": true, "ald": true, "ewo": true, "mni": true, "rke": true, "jec": true, "liv": true, "igg": true, "oad": true, "uou": true, "ioc": true, "tox": true, "wal": true, "rhi": true, "asm": true, "ego": true, "uad": true, "aud": true, "bbi": true, "uba": true,
	"obe": true, "unk": true, "tme": true, "exe": true, "chn": true, "ugg": true, "pta": true, "ogo": true, "mir": true, "ggl": true, "raw": true, "iog": true, "agu": true, "rup": true, "miz": true, "nfu": true, "ait": true, "alp": true, "gil": true, "aem": true,
	"hau": true, "moo": true, "oil": true, "fal": true, "hiz": true, "rys": true, "see": true, "swe": true, "tfu": true, "shn": true, "fte": true, "ewi": true, "bru": true, "cys": true, "nhe": true, "alv": true, "oac": true, "diz": true, "uln": true, "oen": true,
	"ses": true, "ded": true, "hac": true, "sty": true, "ryp": true, "vul": true, "ryo": true, "ssn": true, "mbu": true, "efl": true, "kie": true, "epl": true, "azo": true, "rdo": true, "aps": true, "unv": true, "urt": true, "poc": true, "oul": true, "dog": true,
	"vid": true, "ffl": true, "nki": true, "lev": true, "loa": true, "tud": true, "adv": true, "ogg": true, "vir": true, "ior": true, "ibu": true, "abs": true, "lae": true, "aug": true, "eff": true, "pap": true, "rul": true, "aeo": true, "ocl": true, "odu": true,
	"umo": true, "lym": true, "wom": true, "abr": true, "ewe": true, "cod": true, "opu": true, "cks": true, "oop": true, "azi": true, "too": true, "coo": true, "yme": true, "upr": true, "tod": true, "ubc": true, "igu": true, "ssl": true, "esm": true, "lex": true,
	"obs": true, "dyn": true, "jac": true, "eum": true, "ody": true, "bic": true, "nil": true, "bia": true, "euc": true, "esa": true, "nbe": true, "exo": true, "fan": true, "enz": true, "cce": true, "gia": true, "oel": true, "gly": true, "ebu": true, "ypt": true,
	"ivo": true, "obo": true, "fun": true, "neg": true, "sif": true, "pne": true, "did": true, "elt": true, "abu": true, "epu": true, "uco": true, "eho": true, "iod": true, "suc": true, "oos": true, "sed": true, "lue": true, "fel": true, "swi": true, "dim": true,
	"vor": true, "cem": true, "shr": true, "hyr": true, "tut": true, "ozo": true, "glu": true, "uda": true, "hex": true, "slo": true, "num": true, "efa": true, "oqu": true, "lel": true, "aqu": true, "yce": true, "rut": true, "pag": true, "oom": true, "rla": true,
	"sap": true, "voc": true, "adm": true, "niu": true, "tma": true, "pia": true, "iel": true, "eld": true, "hun": true, "vas": true, "got": true, "yma": true, "fyi": true, "owl": true, "was": true, "rto": true, "onu": true, "osm": true, "blu": true, "upl": true,
	"vag": true, "deb": true, "gou": true, "rau": true, "gur": true, "aye": true, "pai": true, "meg": true, "ulf": true, "oan": true, "eav": true, "sam": true, "pip": true, "yra": true, "sna": true, "fen": true, "wan": true, "ubt": true, "ouc": true, "kil": true,
	"get": true, "ulu": true, "tum": true, "rud": true, "obb": true, "dur": true, "roe": true, "egu": true, "eor": true, "mur": true, "rub": true, "udd": true, "kis": true, "scl": true, "pom": true, "icl": true, "ibb": true, "nee": true, "myo": true, "fes": true,
	"uce": true, "bec": true, "ohe": true, "awa": true, "fas": true, "pig": true, "usa": true, "nur": true, "elu": true, "sus": true, "rfe": true, "hep": true, "alb": true, "gem": true, "rru": true, "sua": true, "ike": true, "hme": true, "ciz": true, "eos": true,
	"apl": true, "bab": true, "edg": true, "kel": true, "sag": true, "owi": true, "eoc": true, "rsu": true, "wil": true, "vio": true, "ldi": true, "nai": true, "ymo": true, "uan": true, "tax": true, "rki": true, "ucc": true, "wri": true, "emu": true, "eit": true,
	"xpe": true, "rgo": true, "lma": true, "ryn": true, "yno": true, "kee": true, "yel": true, "myc": true, "fat": true, "udg": true, "sai": true, "isl": true, "uer": true, "lca": true, "syl": true, "vab": true, "eom": true, "sex": true, "mad": true, "oor": true,
	"ild": true, "nmo": true, "nuc": true, "auc": true, "lmi": true, "upt": true, "sip": true, "ify": true, "bos": true, "xte": true, "sno": true, "kno": true, "teg": true, "eye": true, "kli": true, "uls": true, "way": true, "eot": true, "rpi": true, "osu": true,
	"gol": true, "fou": true, "now": true, "eon": true, "iev": true, "dot": true, "sun": true, "zon": true, "obr": true, "ced": true, "fea": true, "ilt": true, "ygo": true, "oki": true, "bun": true, "tau": true, "eog": true, "cya": true, "uca": true, "rtr": true,
	"nau": true, "uid": true, "mpu": true, "uga": true, "lme": true, "phl": true, "moi": true, "ltu": true, "cup": true, "lmo": true, "lud": true, "sei": true, "lva": true, "nip": true, "irt": true, "ray": true, "yar": true, "etu": true, "sot": true, "cty": true,
	"iba": true, "nho": true, "spu": true, "ues": true, "ogu": true, "mip": true, "nov": true, "gab": true, "olv": true, "rpa": true, "mig": true, "uru": true, "buc": true, "nva": true, "asu": true, "mim": true, "mem": true, "twa": true, "enl": true, "dru": true,
	"nun": true, "izo": true, "urc": true, "rae": true, "idu": true, "gru": true, "rwo": true, "cca": true, "mom": true, "inh": true, "apr": true, "sad": true, "poo": true, "kar": true, "jud": true, "thm": true, "swo": true, "fib": true, "urp": true, "pes": true,
	"nwa": true, "nvo": true, "eem": true, "ync": true, "him": true, "cht": true, "yng": true, "ubr": true, "lta": true, "beg": true, "cav": true, "efr": true, "uel": true, "utc": true, "pee": true, "rbu": true, "mec": true, "nut": true, "lub": true, "oet": true,
	"ebi": true, "dys": true, "ned": true, "tow": true, "iag": true, "lco": true, "imu": true, "hib": true, "mam": true, "yne": true, "npo": true, "vie": true, "gyn": true, "ptu": true, "lgi": true, "rhy": true, "tep": true, "zab": true, "chm": true, "cov": true,
	"rlo": true, "gos": true, "mab": true, "ulc": true, "bow": true, "vac": true, "aze": true, "ium": true, "ips": true, "isu": true, "esq": true, "url": true, "cei": true, "vou": true, "rfi": true, "fru": true, "lly": true, "rui": true, "odd": true, "bod": true,
	"fig": true, "adu": true, "iam": true, "adj": true, "had": true, "ulg": true, "rox": true, "cka": true, "tyr": true, "hoi": true, "eap": true, "rno": true, "nym": true, "orl": true, "aen": true, "fia": true, "kal": true, "nla": true, "rsp": true, "omn": true,
	"anl": true, "ird": true, "yis": true, "fid": true, "kit": true, "upi": true, "hma": true, "ift": true, "vet": true, "raz": true, "tak": true, "hoe": true, "rfu": true, "kab": true, "ofi": true, "cun": true, "uir": true, "aes": true, "bid": true, "xan": true,
	"ndy": true, "deo": true, "bie": true, "nsm": true, "hli": true, "niv": true, "lov": true, "pog": true, "irm": true, "rwa": true, "bum": true, "hig": true, "luo": true, "eha": true, "lew": true, "dai": true, "igm": true, "thl": true, "slu": true, "dib": true,
	"lsi": true, "ney": true, "gib": true, "nei": true, "nsl": true, "nju": true, "shm": true, "ipr": true, "dus": true, "bse": true, "lpi": true, "xid": true, "nnu": true, "gir": true, "xyl": true, "tob": true, "aya": true, "zar": true, "dir": true, "rpl": true,
	"dee": true, "idl": true, "jur": true, "jun": true, "dmi": true, "ask": true, "cub": true, "sod": true, "ifl": true, "nbo": true, "enf": true, "edd": true, "bee": true, "urv": true, "zer": true, "ghe": true, "new": true, "ppa": true, "cob": true, "oya": true,
	"arv": true, "ryt": true, "exu": true, "ntn": true, "orh": true, "lci": true, "nkl": true, "hno": true, "two": true, "nav": true, "nds": true, "inq": true, "coh": true, "ees": true, "ows": true, "oru": true, "ucl": true, "gom": true, "goo": true, "uet": true,
	"nef": true, "wai": true, "cch": true, "liq": true, "viv": true, "kat": true, "oal": true, "owa": true, "phu": true, "muc": true, "pad": true, "rdl": true, "rtl": true, "hus": true, "pep": true, "fit": true, "hni": true, "ypi": true, "otu": true, "nwo": true,
	"olt": true, "bag": true, "obu": true, "elm": true, "iap": true, "wle": true, "nba": true, "gog": true, "ilu": true, "amu": true, "gme": true, "try": true, "idg": true, "utb": true, "zen": true, "yni": true, "oit": true, "als": true, "agl": true, "amy": true,
	"civ": true, "wag": true, "eag": true, "urd": true, "ymi": true, "dag": true, "onb": true, "doo": true, "cib": true, "ynt": true, "cic": true, "sav": true, "yal": true, "bib": true, "fai": true, "gyr": true, "oec": true, "acl": true, "ofe": true, "xin": true,
	"zzl": true, "emm": true, "dun": true, "usp": true, "xpl": true, "vig": true, "opy": true, "tei": true, "nbr": true, "dod": true, "osy": true, "pru": true, "pso": true, "smu": true, "mio": true, "nri": true, "mif": true, "isr": true, "fet": true, "hyo": true,
	"uvi": true, "isf": true, "uph": true, "pio": true, "yop": true, "lul": true, "reu": true, "rak": true, "isb": true, "ubo": true, "iki": true, "quo": true, "ohy": true, "lil": true, "izz": true, "ubd": true, "irl": true, "mob": true, "aid": true, "how": true,
	"eps": true, "egl": true, "uor": true, "npl": true, "nra": true, "dei": true, "neb": true, "poe": true, "apu": true, "aka": true, "sog": true, "isk": true, "oas": true, "dyl": true, "deg": true, "oub": true, "oup": true, "lge": true, "utl": true, "rmu": true,
	"iec": true, "sni": true, "ubm": true, "lol": true, "lvi": true, "dve": true, "ahe": true, "elp": true, "fee": true, "eau": true, "kne": true, "wha": true, "wei": true, "tst": true, "ubp": true, "nro": true, "jus": true, "shu": true, "adl": true, "ipu": true,
	"giz": true, "nae": true, "oxa": true, "kan": true, "pau": true, "nbu": true, "aet": true, "nua": true, "haw": true, "teu": true, "deh": true, "etc": true, "tup": true, "ory": true, "xic": true, "boi": true, "yso": true, "nwi": true, "law": true, "nmi": true,
	"lef": true, "dua": true, "onj": true, "myr": true, "erk": true, "eup": true, "igl": true, "zyg": true, "onh": true, "mne": true, "lfi": true, "agm": true, "tad": true, "suf": true, "inl": true, "rex": true, "iid": true, "eus": true, "hry": true, "pab": true,
	"bai": true, "ioi": true, "gun": true, "icy": true, "rfo": true, "itl": true, "cow": true, "loq": true, "aim": true, "odl": true, "siz": true, "das": true, "gga": true, "stm": true, "rug": true, "sos": true, "hoa": true, "eec": true, "ayi": true, "key": true,
	"anh": true, "xer": true, "rgu": true, "cqu": true, "tla": true, "yre": true, "fam": true, "utu": true, "eir": true, "eid": true, "bef": true, "ifu": true, "ety": true, "toe": true, "pub": true, "ups": true, "aha": true, "aty": true, "ngs": true, "ttr": true,
	"yse": true, "req": true, "toa": true, "nev": true, "sui": true, "big": true, "sir": true, "gau": true, "mno": true, "xen": true, "gum": true, "ckb": true, "ecc": true, "hti": true, "rfa": true, "yon": true, "tuo": true, "lch": true, "hwa": true, "rfl": true,
	"twe": true, "ley": true, "hif": true, "rcl": true, "amn": true, "arf": true, "gad": true, "laz": true, "lga": true, "rah": true, "rbr": true, "egg": true, "isg": true, "joi": true, "npu": true, "wne": true, "bje": true, "tus": true, "dwa": true, "hav": true,
	"dma": true, "seq": true, "gai": true, "xil": true, "roh": true, "bom": true, "utw": true, "nlo": true, "oof": true, "dap": true, "ymb": true, "hfu": true, "isd": true, "eek": true, "rej": true, "rgr": true, "tsh": true, "pae": true, "hak": true, "mye": true,
	"acq": true, "liu": true, "ffr": true, "pst": true, "rpu": true, "enh": true, "pno": true, "lka": true, "ibo": true, "utp": true, "rbl": true, "odr": true, "nzo": true, "aig": true, "irs": true, "rok": true, "eod": true, "yer": true, "oxe": true, "dst": true,
	"bif": true, "who": true, "fug": true, "upa": true, "urf": true, "noe": true, "lfu": true, "eex": true, "bba": true, "atl": true, "ofl": true, "lui": true, "mud": true, "ads": true, "awn": true, "bso": true, "goi": true, "rwi": true, "etl": true, "aea": true,
	"exh": true, "rym": true, "wra": true, "pus": true, "bco": true, "rur": true, "dgi": true, "lbu": true, "lal": true, "sob": true, "soi": true, "elf": true, "oic": true, "cyl": true, "kma": true, "usk": true, "aru": true, "ryl": true, "psa": true, "elv": true,
	"gus": true, "dju": true, "enr": true, "sew": true, "umu": true, "erj": true, "asy": true, "bsc": true, "bad": true, "awl": true, "jug": true, "eim": true, "thw": true, "ymn": true, "lbo": true, "fau": true, "lyz": true, "god": true, "soa": true, "mov": true,
	"hyg": true, "eiv": true, "wes": true, "ffu": true, "voi": true, "stf": true, "utf": true, "noo": true, "els": true, "rue": true, "zoi": true, "ckw": true, "zan": true, "moe": true, "gid": true, "ryi": true, "myt": true, "vap": true, "omu": true, "uic": true,
	"aed": true, "nsf": true, "sev": true, "dhe": true, "ryg": true, "rqu": true, "ldo": true, "mna": true, "owd": true, "rwe": true, "rcr": true, "rdr": true, "aza": true, "ggr": true, "alf": true, "ulm": true, "rry": true, "unu": true, "egm": true, "fem": true,
	"afe": true, "idn": true, "abd": true, "eaf": true, "ebl": true, "axo": true, "nyl": true, "owb": true, "haf": true, "nsy": true, "nwe": true, "cim": true, "gha": true, "wli": true, "otc": true, "jou": true, "oer": true, "sas": true, "eju": true, "uge": true,
	"eil": true, "wir": true, "ysa": true, "lpa": true, "kha": true, "ady": true, "gop": true, "gag": true, "sys": true, "urm": true, "xpo": true, "wre": true, "ubu": true, "ogy": true, "awe": true, "nsw": true, "axe": true, "osh": true, "lki": true, "day": true,
	"eny": true, "lth": true, "bry": true, "hmi": true, "roz": true, "fix": true, "lto": true, "fum": true, "yot": true, "saf": true, "bem": true, "oud": true, "lyg": true, "lak": true, "thn": true, "hut": true, "ovo": true, "sug": true, "mle": true, "kni": true,
	"teb": true, "ixe": true, "seg": true, "leh": true, "dum": true, "rnu": true, "ely": true, "doe": true, "chw": true, "bog": true, "mys": true, "oes": true, "loy": true, "ngt": true, "lyi": true, "luv": true, "yps": true, "ccl": true, "kst": true, "emn": true,
	"ied": true, "ypn": true, "ska": true, "soo": true, "bdo": true, "nbl": true, "doi": true, "fon": true, "uie": true, "deu": true, "ckn": true, "aum": true, "ehy": true, "ygi": true, "loe": true, "hru": true, "box": true, "vot": true, "ngh": true, "zie": true,
	"dew": true, "fti": true, "wab": true, "ucu": true, "cai": true, "doa": true, "seb": true, "eez": true, "env": true, "adh": true, "hya": true, "inb": true, "dex": true, "atm": true, "gho": true, "bew": true, "lke": true, "lst": true, "roy": true, "hiv": true,
	"xio": true, "fab": true, "iad": true, "oho": true, "gut": true, "lbe": true, "maz": true, "xce": true, "iaz": true, "nhu": true, "iur": true, "ilm": true, "cae": true, "ifa": true, "tui": true, "rsc": true, "ums": true, "pup": true, "iru": true, "yge": true,
	"mau": true, "yes": true, "onk": true, "uve": true, "eki": true, "uzz": true, "tym": true, "eev": true, "duo": true, "mix": true, "beh": true, "lax": true, "eke": true, "cne": true, "pow": true, "dox": true, "max": true, "ffo": true, "dau": true, "dsh": true,
	"cof": true, "inw": true, "tav": true, "zol": true, "gig": true, "rik": true, "cyp": true, "rvo": true, "eob": true, "ixi": true, "tba": true, "otl": true, "tok": true, "nak": true, "lfa": true, "npi": true, "nyc": true, "oft": true, "ugu": true, "yca": true,
	"lda": true, "uas": true, "zle": true, "ats": true, "boc": true, "wak": true, "tfi": true, "lya": true, "bob": true, "ols": true, "yte": true, "sre": true, "nus": true, "nhi": true, "hbo": true, "aec": true, "xon": true, "yos": true, "ilv": true, "onw": true,
	"lug": true, "giv": true, "oye": true, "vai": true, "kho": true, "oze": true, "arw": true, "pay": true, "odg": true, "ged": true, "nib": true, "ulv": true, "heb": true, "cyn": true, "ugi": true, "dho": true, "ved": true, "uam": true, "dup": true, "dwo": true,
	"xpr": true, "idr": true, "ndw": true, "xim": true, "ypa": true, "bud": true, "pok": true, "ohi": true, "ams": true, "bsi": true, "uab": true, "gym": true, "aic": true, "kir": true, "hyc": true, "jar": true, "bte": true, "obt": true, "lba": true, "xat": true,
	"gst": true, "vea": true, "boy": true, "you": true, "hmo": true, "hul": true, "taf": true, "lcu": true, "ofa": true, "wid": true, "unj": true, "ruf": true, "awi": true, "rgl": true, "oam": true, "hwo": true, "lfo": true, "saw": true, "tae": true, "lir": true,
	"umn": true, "sef": true, "llb": true, "xia": true, "epp": true, "mah": true, "fav": true, "tbo": true, "zym": true, "tef": true, "hyn": true, "ury": true, "yab": true, "any": true, "usu": true, "nbi": true, "awk": true, "llm": true, "ika": true, "nmu": true,
	"ffa": true, "vei": true, "rax": true, "toz": true, "xci": true, "olp": true, "ckm": true, "dwi": true, "dmo": true, "map": true, "thf": true, "lsh": true, "kes": true, "jer": true, "idy": true, "lbi": true, "obj": true, "njo": true, "tew": true, "elc": true,
	"pim": true, "nka": true, "ilk": true, "tmo": true, "xis": true, "neq": true, "lux": true, "cag": true, "enw": true, "hev": true, "tex": true, "pug": true, "dob": true, "azz": true, "nru": true, "ksh": true, "fut": true, "nir": true, "sbe": true, "etw": true,
	"vem": true, "uld": true, "cui": true, "eei": true, "kon": true, "icc": true, "tiu": true, "dme": true, "xam": true, "pav": true, "tsi": true, "fei": true, "giu": true, "bug": true, "kam": true, "mae": true, "mst": true, "rii": true, "mli": true, "haz": true,
	"lwo": true, "olf": true, "nhy": true, "gob": true, "meo": true, "xac": true, "iob": true, "orw": true, "eio": true, "xti": true, "zoa": true, "feu": true, "lse": true, "tpr": true, "jam": true, "oog": true, "pei": true, "mee": true, "pud": true, "ymm": true,
	"irk": true, "eje": true, "tsm": true, "ghi": true, "unq": true, "fos": true, "ndb": true, "hov": true, "wif": true, "ndm": true, "myx": true, "wro": true, "cko": true, "bak": true, "ypr": true, "goe": true, "vib": true, "imn": true, "tof": true, "wni": true,
	"ywo": true, "nof": true, "heu": true, "ucr": true, "oag": true, "ofo": true, "zot": true, "wig": true, "ynd": true, "stp": true, "miu": true, "ubj": true, "ckh": true, "btr": true, "fed": true, "sba": true, "oka": true, "sfu": true, "aym": true, "icn": true,
	"uip": true, "oem": true, "yol": true, "myl": true, "xpa": true, "vad": true, "ief": true, "wad": true, "ity": true, "snu": true, "htl": true, "rdu": true, "oha": true, "hay": true, "lsa": true, "may": true, "stc": true, "hiu": true, "foc": true, "bui": true,
	"utg": true, "lyo": true, "kwa": true, "inm": true, "tah": true, "tuf": true, "irg": true, "ews": true, "kna": true, "ths": true, "bip": true, "yac": true, "xcu": true, "xit": true, "mps": true, "chb": true, "rtm": true, "xal": true, "bap": true, "ked": true,
	"eun": true, "lpe": true, "pik": true, "ttu": true, "afi": true, "pyl": true, "kra": true, "urk": true, "rey": true, "nze": true, "ubf": true, "dha": true, "cym": true, "bde": true, "ydo": true, "hew": true, "nub": true, "bdi": true, "ihe": true, "kag": true,
	"hla": true, "aho": true, "psu": true, "ntw": true, "ndf": true, "ptr": true, "oxo": true, "inj": true, "sky": true, "gaz": true, "ckf": true, "goa": true, "wol": true, "rty": true, "ots": true, "uai": true, "jan": true, "lup": true, "yda": true, "ssm": true,
	"peu": true, "orf": true, "oap": true, "lso": true, "gap": true, "rts": true, "lyb": true, "kro": true, "wic": true, "mok": true, "psh": true, "ciu": true, "uke": true, "yba": true, "ilb": true, "tuc": true, "yog": true, "yci": true, "ods": true, "aml": true,
	"uiv": true, "tsc": true, "dsm": true, "ieg": true, "xtu": true, "fly": true, "yga": true, "tsp": true, "jin": true, "ayl": true, "rds": true, "dae": true, "sfi": true, "egn": true, "vec": true, "say": true, "ytr": true, "bau": true, "nox": true, "olk": true,
	"dyi": true, "stn": true, "ecy": true, "uso": true, "kwo": true, "bbo": true, "pum": true, "won": true, "zop": true, "lyr": true, "yom": true, "pyo": true, "eif": true, "dry": true, "nlu": true, "aux": true, "pif": true, "uea": true, "utd": true, "gmo": true,
	"uac": true, "tbr": true, "ils": true, "eyi": true, "axa": true, "ckt": true, "cak": true, "ygr": true, "peo": true, "uee": true, "anz": true, "aby": true, "rct": true, "aub": true, "ppu": true, "ngb": true, "ioe": true, "isy": true, "anq": true, "yoc": true,
	"rkl": true, "lwa": true, "gee": true, "kol": true, "foi": true, "rya": true, "huc": true, "ulk": true, "cef": true, "tca": true, "kid": true, "rek": true, "seo": true, "wav": true, "syr": true, "lua": true, "ugl": true, "ubv": true, "wen": true, "gov": true,
	"sfo": true, "bim": true, "uot": true, "oir": true, "ezi": true, "goc": true, "dfi": true, "ckp": true, "taw": true, "xua": true, "toh": true, "eya": true, "nts": true, "kor": true, "scy": true, "kto": true, "nph": true, "pma": true, "pam": true, "kyl": true,
	"wed": true, "sof": true, "owt": true, "ayo": true, "syp": true, "hok": true, "lyn": true, "enb": true, "nwr": true, "tov": true, "uod": true, "ajo": true, "kla": true, "lce": true, "ysh": true, "yde": true, "upb": true, "mih": true, "xec": true, "xem": true,
	"ofu": true, "eze": true, "ahi": true, "owm": true, "joy": true, "yea": true, "ael": true, "pme": true, "olc": true, "oeb": true, "cec": true, "dbo": true, "tfo": true, "sgr": true, "ozi": true, "ywa": true, "ncy": true, "ntm": true, "eof": true, "chp": true,
	"nje": true, "yho": true, "naf": true, "ims": true, "enm": true, "ooi": true, "gae": true, "aup": true, "peg": true, "stw": true, "eoi": true, "gei": true, "khe": true, "kul": true, "yct": true, "gim": true, "tyc": true, "wam": true, "yod": true, "lpo": true,
	"ooz": true, "yxo": true, "tse": true, "oum": true, "cuc": true, "viz": true, "lho": true, "dda": true, "nud": true, "arh": true, "cud": true, "rao": true, "uxi": true, "mei": true, "llf": true, "uag": true, "sud": true, "ctl": true, "chs": true, "dfu": true,
	"ihy": true, "dym": true, "ysp": true, "eug": true, "tso": true, "kad": true, "wie": true, "xor": true, "buf": true, "zze": true, "rnm": true, "mug": true, "elb": true, "eft": true, "eef": true, "aor": true, "dov": true, "heg": true, "dso": true, "ssh": true,
	"caf": true, "omf": true, "vip": true, "nsk": true, "jum": true, "rfr": true, "ooc": true, "sov": true, "lhe": true, "nuf": true, "yrr": true, "htf": true, "iew": true, "ryc": true, "oko": true, "eeb": true, "dba": true, "ako": true, "sts": true, "adw": true,
	"rsl": true, "exs": true, "bei": true, "zzi": true, "bdu": true, "dad": true, "bam": true, "tco": true, "olm": true, "bep": true, "ulb": true, "nny": true, "sbo": true, "llw": true, "ybe": true, "hug": true, "fog": true, "dla": true, "itm": true, "esb": true,
	"lls": true, "inp": true, "ihi": true, "cua": true, "rka": true, "isq": true, "tfa": true, "pyg": true, "eiz": true, "lgo": true, "oei": true, "uty": true, "itz": true, "ngw": true, "oyi": true, "shw": true, "ghb": true, "jor": true, "dvi": true, "ogm": true,
	"joc": true, "xha": true, "bop": true, "sue": true, "vau": true, "upu": true, "ybo": true, "vok": true, "sut": true, "ssy": true, "vow": true, "tih": true, "jes": true, "ewh": true, "kia": true, "gac": true, "owh": true, "paw": true, "its": true, "shb": true,
	"jol": true, "irp": true, "kbo": true, "eic": true, "esk": true, "pew": true, "kou": true, "ubg": true, "atf": true, "rua": true, "nui": true, "lox": true, "bve": true, "vey": true, "dwe": true, "due": true, "mib": true, "noa": true, "kai": true, "mum": true,
	"kas": true, "naw": true, "pex": true, "tsa": true, "dlo": true, "ahu": true, "sde": true, "esw": true, "afr": true, "oed": true, "sfe": true, "nza": true, "xos": true, "xur": true, "ehi": true, "anf": true, "gwo": true, "ndh": true, "kew": true, "oep": true,
	"oak": true, "dca": true, "ssw": true, "esl": true, "daw": true, "kep": true, "ayb": true, "bme": true, "tga": true, "dub": true, "ldr": true, "veg": true, "puc": true, "xop": true, "utm": true, "tpo": true, "bay": true, "upc": true, "gbo": true, "yor": true,
	"kem": true, "kim": true, "oeo": true, "maj": true, "xot": true, "awb": true, "xag": true, "ioa": true, "ueb": true, "esy": true, "oie": true, "ybr": true, "tzi": true, "ugn": true, "tiq": true, "bju": true, "biu": true, "dfa": true, "agh": true, "nya": true,
	"jap": true, "ccr": true, "uia": true, "tdo": true, "wma": true, "nzi": true, "pty": true, "ewr": true, "yss": true, "yen": true, "ets": true, "lof": true, "ckr": true, "yhe": true, "mew": true, "naz": true, "rhu": true, "yoi": true, "seh": true, "ooe": true,
	"zel": true, "veo": true, "llh": true, "zza": true, "ceb": true, "euk": true, "ejo": true, "etm": true, "lyd": true, "sbu": true, "nkn": true, "roj": true, "arq": true, "uml": true, "onq": true, "ebb": true, "ldl": true, "tsu": true, "eaw": true, "nuo": true,
	"nsn": true, "bub": true, "fad": true, "xcl": true, "fag": true, "xco": true, "iin": true, "tge": true, "cuo": true, "adn": true, "osk": true, "acy": true, "chf": true, "lfe": true, "wou": true, "cox": true, "iny": true, "vom": true, "ekn": true, "msh": true,
	"gyp": true, "hik": true, "opn": true, "opm": true, "xip": true, "edb": true, "ixt": true, "ndp": true, "lro": true, "ayw": true, "ylu": true, "dva": true, "cah": true, "ngf": true, "moh": true, "wde": true, "odw": true, "kfu": true, "jag": true, "xto": true,
	"hts": true, "ays": true, "byr": true, "kur": true, "rir": true, "piz": true, "eul": true, "bmi": true, "nja": true, "eia": true, "von": true, "tik": true, "nue": true, "xyg": true, "enj": true, "ilf": true, "wns": true, "zil": true, "gif": true, "isn": true,
	"aik": true, "dse": true, "owp": true, "adf": true, "eds": true, "raj": true, "yat": true, "sfa": true, "upo": true, "tze": true, "ubh": true, "ysm": true, "elw": true, "sve": true, "meb": true, "zea": true, "rtn": true, "gth": true, "vam": true, "hua": true,
	"tay": true, "ixa": true, "mfo": true, "asq": true, "ssb": true, "ilg": true, "sgu": true, "adg": true, "loh": true, "kip": true, "tlo": true, "sak": true, "wbe": true, "pwo": true, "rnl": true, "bne": true, "oex": true, "dik": true, "lds": true, "apy": true,
	"geb": true, "cly": true, "rml": true, "sku": true, "uos": true, "moa": true, "zit": true, "atw": true, "alw": true, "pem": true, "stb": true, "gef": true, "keb": true, "tpa": true, "kic": true, "nty": true, "dav": true, "uef": true, "sow": true, "rdm": true,
	"oje": true, "bae": true, "rks": true, "rju": true, "kea": true, "daz": true, "abn": true, "vif": true, "cew": true, "bma": true, "ehu": true, "etf": true, "xie": true, "zem": true, "ayf": true, "iem": true, "jel": true, "jet": true, "afo": true, "ntg": true,
	"wax": true, "lha": true, "atb": true, "kfi": true, "rns": true, "tsw": true, "rlu": true, "afa": true, "bta": true, "chc": true, "kri": true, "aja": true, "isj": true, "uki": true, "rpt": true, "gav": true, "nsv": true, "rtw": true, "yze": true, "chd": true,
	"fox": true, "bca": true, "yet": true, "apn": true, "rsw": true, "anj": true, "ssf": true, "jas": true, "sax": true, "zor": true, "aws": true, "sst": true, "xpi": true, "piu": true, "jew": true, "gmi": true, "ilc": true, "ily": true, "afl": true, "bpr": true,
	"klo": true, "dsi": true, "noh": true, "eja": true, "yag": true, "siu": true, "wbo": true, "isw": true, "beb": true, "biv": true, "itn": true, "juv": true, "nyi": true, "ssp": true, "gew": true, "byt": true, "udl": true, "tbu": true, "bha": true, "hyb": true,
	"soe": true, "xhi": true, "hub": true, "bti": true, "rgy": true, "wse": true, "eew": true, "nik": true, "onz": true, "alr": true, "uak": true, "tbe": true, "yok": true, "awf": true, "bbr": true, "hba": true, "wba": true, "xcr": true, "nvu": true, "inr": true,
	"oui": true, "sko": true, "dof": true, "rsm": true, "oys": true, "pyc": true, "ezz": true, "cay": true, "mef": true, "tcr": true, "wsh": true, "bov": true, "jon": true, "xoc": true, "yam": true, "boe": true, "myd": true, "owf": true, "nih": true, "iko": true,
	"irb": true, "kot": true, "luf": true, "vex": true, "lyh": true, "umv": true, "irn": true, "ngm": true, "fow": true, "oov": true, "bys": true, "ouv": true, "kre": true, "adb": true, "ydi": true, "ddo": true, "huf": true, "mya": true, "lyl": true, "nzy": true,
	"myi": true, "aei": true, "pye": true, "wwo": true, "pfu": true, "pbo": true, "cee": true, "rih": true, "otm": true, "ieu": true, "lah": true, "bsu": true, "yta": true, "otw": true, "hwe": true, "thb": true, "lld": true, "zam": true, "aiv": true, "uiz": true,
	"aia": true, "bno": true, "ysc": true, "ozy": true, "roq": true, "jut": true, "ahm": true, "oww": true, "oau": true, "yur": true, "uif": true, "aeg": true, "xod": true, "oig": true, "eys": true, "dpa": true, "rgh": true, "erq": true, "iho": true, "fta": true,
	"eka": true, "gow": true, "mfu": true, "rdw": true, "ugo": true, "nup": true, "knu": true, "ipy": true, "ygm": true, "elh": true, "ghl": true, "uko": true, "auf": true, "bah": true, "iox": true, "yfu": true, "koo": true, "eyl": true, "wnl": true, "toy": true,
	"ipm": true, "edf": true, "zli": true, "doz": true, "iov": true, "kop": true, "kap": true, "sdi": true, "lfl": true, "pyt": true, "bez": true, "xpu": true, "dsp": true, "hta": true, "shf": true, "otb": true, "tfl": true, "aje": true, "lye": true, "rdn": true,
	"umf": true, "yfi": true, "tbl": true, "sht": true, "nii": true, "pef": true, "tth": true, "rnf": true, "gwa": true, "akh": true, "baw": true, "zom": true, "orv": true, "ahy": true, "hho": true, "msi": true, "mpy": true, "gdo": true, "geu": true, "lyw": true,
	"mse": true, "oyl": true, "fuc": true, "ilp": true, "edw": true, "ubn": true, "okl": true, "coy": true, "ofr": true, "obv": true, "wac": true, "mro": true, "ezo": true, "uav": true, "lok": true, "ouf": true, "lwi": true, "ply": true, "eoe": true, "hox": true,
	"lmu": true, "hna": true, "rja": true, "hud": true, "bev": true, "web": true, "pwa": true, "voy": true, "cni": true, "ndn": true, "nks": true, "ybu": true, "sby": true, "ozz": true, "gfi": true, "ycn": true, "dbe": true, "sdo": true, "hst": true, "rwh": true,
	"tue": true, "gsh": true, "ksi": true, "awd": true, "jaw": true, "tty": true, "ldf": true, "jub": true, "nwh": true, "eoa": true, "tyi": true, "oua": true, "tys": true, "kom": true, "sra": true, "jig": true, "ivu": true, "niq": true, "wst": true, "bho": true,
	"lln": true, "ohu": true, "waf": true, "yit": true, "itf": true, "wet": true, "ogh": true, "oms": true, "aku": true, "anb": true, "eym": true, "nug": true, "rtf": true, "dih": true, "ctn": true, "wau": true, "uxe": true, "biz": true, "esn": true, "uxo": true,
	"iwa": true, "hui": true, "kya": true, "lii": true, "cuf": true, "cyr": true, "oue": true, "cue": true, "awo": true, "azu": true, "aiz": true, "ylv": true, "lgu": true, "xog": true, "ids": true, "wim": true, "uxu": true, "xta": true, "tya": true, "six": true,
	"irw": true, "mso": true, "ddu": true, "kwi": true, "kbi": true, "wiv": true, "byl": true, "adc": true, "sro": true, "ilh": true, "llp": true, "evu": true, "ybi": true, "tyo": true, "atn": true, "kme": true, "anr": true, "gaw": true, "mik": true, "lpr": true,
	"rye": true, "oio": true, "ilw": true, "bvi": true, "yzo": true, "xol": true, "uds": true, "cno": true, "rnb": true, "ksm": true, "ovu": true, "ywi": true, "nky": true, "etb": true, "pob": true, "xca": true, "yaw": true, "anw": true, "ugm": true, "dah": true,
	"btu": true, "agy": true, "jul": true, "ggo": true, "ddr": true, "iae": true, "ftl": true, "zeb": true, "eea": true, "bey": true, "htn": true, "lks": true, "asl": true, "xab": true, "yem": true, "kta": true, "shp": true, "yza": true, "xom": true, "yas": true,
	"luk": true, "oml": true, "imy": true, "job": true, "etn": true, "zoc": true, "kef": true, "elk": true, "iha": true, "hye": true, "iml": true, "enp": true, "gec": true, "yak": true, "viu": true, "ufa": true, "feb": true, "dfo": true, "foa": true, "jai": true,
	"veh": true, "sda": true, "wki": true, "gip": true, "zet": true, "raq": true, "osl": true, "rje": true, "eox": true, "upf": true, "mez": true, "enk": true, "boh": true, "rld": true, "yrm": true, "kba": true, "ryb": true, "bcl": true, "aio": true, "ems": true,
	"baz": true, "poa": true, "uny": true, "yrt": true, "ceu": true, "ltl": true, "gba": true, "fev": true, "ntf": true, "pez": true, "zir": true, "eyn": true, "mvi": true, "oax": true, "kso": true, "ygl": true, "ewl": true, "yxi": true, "ddy": true, "dek": true,
	"loz": true, "lky": true, "oim": true, "odh": true, "ags": true, "kwe": true, "ldn": true, "abj": true, "eml": true, "hpo": true, "owc": true, "kok": true, "aev": true, "dja": true, "miv": true, "ayn": true, "dbu": true, "xib": true, "muf": true, "feo": true,
	"anv": true, "buk": true, "kum": true, "euv": true, "xas": true, "iau": true, "lix": true, "hsh": true, "hwi": true, "rkm": true, "mep": true, "tbi": true, "iof": true, "pco": true, "sey": true, "aeu": true, "moz": true, "ixo": true, "tmi": true, "dbr": true,
	"zog": true, "kib": true, "erz": true, "sbi": true, "kbe": true, "oev": true, "rdb": true, "tdr": true, "coz": true, "kke": true, "hey": true, "yru": true, "yfo": true, "tcl": true, "sva": true, "guo": true, "ifr": true, "nkt": true, "daf": true, "xiv": true,
	"caj": true, "rwr": true, "xyc": true, "uem": true, "dvo": true, "zal": true, "dii": true, "fts": true, "cig": true, "ytt": true, "lvu": true, "owr": true, "ysu": true, "jos": true, "lfr": true, "ieb": true, "iwi": true, "tpi": true, "ccy": true, "upg": true,
	"ymu": true, "wap": true, "oyo": true, "ldb": true, "nkf": true, "pue": true, "emy": true, "uqu": true, "wme": true, "tgr": true, "foe": true, "jau": true, "kun": true, "dna": true, "wsi": true, "std": true, "amf": true, "pbr": true, "nax": true, "gfu": true,
	"ndc": true, "riq": true, "kru": true, "mfi": true, "oea": true, "xys": true, "ipn": true, "anm": true, "ngy": true, "eza": true, "egy": true, "uva": true, "dye": true, "ryw": true, "bpe": true, "kpo": true, "gda": true, "pki": true, "dth": true, "suo": true,
	"cyg": true, "rze": true, "agb": true, "joh": true, "eyb": true, "ctf": true, "jab": true, "sru": true, "doh": true, "aol": true, "dyt": true, "akl": true, "sox": true, "adp": true, "eaz": true, "teh": true, "cyo": true, "lgr": true, "dui": true, "zap": true,
	"twr": true, "hyi": true, "bch": true, "tev": true, "hpr": true, "eyo": true, "gey": true, "wip": true, "rmy": true, "nkh": true, "elr": true, "avu": true, "ckc": true, "zos": true, "coq": true, "tza": true, "dje": true, "idw": true, "umd": true, "noz": true,
	"hhe": true, "geh": true, "kei": true, "wfu": true, "tsk": true, "ouk": true, "keh": true, "ipw": true, "hef": true, "uib": true, "hdr": true, "xed": true, "kio": true, "puf": true, "hbe": true, "ued": true, "oab": true, "rsk": true, "xig": true, "xar": true,
	"yad": true, "itw": true, "dak": true, "myg": true, "noy": true, "btl": true, "oob": true, "djo": true, "asb": true, "fne": true, "pyi": true, "tpu": true, "wur": true, "lpt": true, "hbr": true, "gay": true, "aal": true, "kos": true, "ngd": true, "dbi": true,
	"utv": true, "pox": true, "dfl": true, "msc": true, "nkr": true, "gbe": true, "zim": true, "upw": true, "opw": true, "yie": true, "pib": true, "sah": true, "yap": true, "deq": true, "laf": true, "eeh": true, "htm": true, "nah": true, "htw": true, "ilr": true,
	"gto": true, "bej": true, "rtg": true, "dut": true, "llt": true, "ecd": true, "hah": true, "wfi": true, "odc": true, "bwo": true, "anp": true, "ywe": true, "auk": true, "rps": true, "kah": true, "edm": true, "odm": true, "osq": true, "pov": true, "iep": true,
	"ksp": true, "nmy": true, "mho": true, "dga": true, "dno": true, "bpa": true, "ogw": true, "pah": true, "biq": true, "eip": true, "jib": true, "xch": true, "pbe": true, "usb": true, "zia": true, "ffs": true, "peb": true, "lwe": true, "tgu": true, "rdh": true,
	"iya": true, "dud": true, "iex": true, "tni": true, "rdf": true, "gwi": true, "ahl": true, "rnw": true, "olg": true, "tpl": true, "upd": true, "akr": true, "rix": true, "dej": true, "eyf": true, "zeu": true, "lih": true, "raa": true, "umc": true, "wdi": true,
	"dgm": true, "iun": true, "buz": true, "vro": true, "tek": true, "kse": true, "akt": true, "uvr": true, "muz": true, "hco": true, "bek": true, "hof": true, "puk": true, "gnm": true, "azy": true, "wso": true, "kak": true, "gnu": true, "dsc": true, "adt": true,
	"dco": true, "cok": true, "eyw": true, "yed": true, "skl": true, "iif": true, "zed": true, "ueu": true, "ssc": true, "uze": true, "ygd": true, "eik": true, "dpi": true, "oks": true, "ptl": true, "pry": true, "obd": true, "eov": true, "ldu": true, "hso": true,
	"jea": true, "agw": true, "ogs": true, "ihu": true, "vog": true, "uka": true, "utn": true, "gub": true, "olh": true, "vos": true, "otp": true, "soh": true, "tug": true, "xif": true, "zzo": true, "oku": true, "oym": true, "aji": true, "buo": true, "uay": true,
	"kif": true, "hue": true, "pca": true, "shy": true, "puz": true, "dya": true, "vee": true, "rsy": true, "wov": true, "ekt": true, "lvo": true, "ldw": true, "fue": true, "ufl": true, "abh": true, "jal": true, "uei": true, "yfl": true, "yha": true, "neh": true,
	"wke": true, "olb": true, "nyw": true, "ndg": true, "bly": true, "baf": true, "mow": true, "ypl": true, "igs": true, "bby": true, "gep": true, "xyp": true, "owo": true, "lpl": true, "bfu": true, "thd": true, "gta": true, "ghh": true, "ogb": true, "wiz": true,
	"amr": true, "tna": true, "hpa": true, "uft": true, "hfi": true, "chh": true, "awm": true, "jov": true, "rvu": true, "odb": true, "wla": true, "nyo": true, "ysy": true, "mwo": true, "ryd": true, "cku": true, "nys": true, "gwe": true, "uec": true, "fud": true,
	"jit": true, "rtb": true, "ioh": true, "awt": true, "ayd": true, "jee": true, "hek": true, "koi": true, "udr": true, "tfe": true, "iax": true, "wye": true, "jim": true, "dpo": true, "xap": true, "aju": true, "jad": true, "iju": true, "eie": true, "ouz": true,
	"jeo": true, "sik": true, "kaw": true, "ohn": true, "utz": true, "zur": true, "uoi": true, "ewd": true, "xyt": true, "sfr": true, "pda": true, "dpr": true, "fim": true, "kdo": true, "sga": true, "usq": true, "pwe": true, "gry": true, "ayt": true, "xho": true,
	"dyp": true, "ghf": true, "elg": true, "thp": true, "kay": true, "maw": true, "dhi": true, "pth": true, "gyl": true, "apb": true, "llc": true, "ycu": true, "syb": true, "dch": true, "amw": true, "wah": true, "maf": true, "ftw": true, "rkn": true, "oiz": true,
	"mnu": true, "hdo": true, "ekk": true, "nxi": true, "zid": true, "ckd": true, "piq": true, "nss": true, "kup": true, "yau": true, "bii": true, "alh": true, "jav": true, "obn": true, "bsp": true, "auv": true, "ayu": true, "yid": true, "hsi": true, "dgr": true,
	"nkw": true, "ngk": true, "omt": true, "sok": true, "utj": true, "bfo": true, "fod": true, "ipb": true, "itb": true, "meu": true, "fif": true, "ipc": true, "kti": true, "ewt": true, "rko": true, "klu": true, "aar": true, "beq": true, "wbr": true, "stt": true,
	"rkh": true, "apm": true, "irh": true, "zai": true, "lpu": true, "tyn": true, "gti": true, "ybl": true, "zig": true, "otf": true, "igw": true, "lbr": true, "sju": true, "bik": true, "cza": true, "eoz": true, "xul": true, "ufi": true, "moy": true, "nkb": true,
	"uaw": true, "bcu": true, "yah": true, "jaz": true, "hbu": true, "apw": true, "pfl": true, "lra": true, "dyb": true, "yzi": true, "rnt": true, "irv": true, "kbu": true, "uio": true, "wth": true, "zad": true, "zip": true, "rcy": true, "hsa": true, "eeg": true,
	"ybd": true, "bcr": true, "ldh": true, "gud": true, "lko": true, "few": true, "jil": true, "hpi": true, "thh": true, "ldm": true, "fak": true, "akk": true, "lms": true, "fov": true, "lri": true, "lsm": true, "jej": true, "mla": true, "nrh": true, "hii": true,
	"kyr": true, "iry": true, "jok": true, "eyd": true, "pba": true, "jui": true, "bhe": true, "shk": true, "fuz": true, "bto": true, "hao": true, "uku": true, "oeu": true, "chk": true, "hoz": true, "msp": true, "tii": true, "rly": true, "xad": true, "lyf": true,
	"owg": true, "rij": true, "uig": true, "aks": true, "ija": true, "sek": true, "dti": true, "psp": true, "pmo": true, "etz": true, "udu": true, "ruo": true, "skr": true, "evr": true, "dcr": true, "ebt": true, "yfa": true, "oxb": true, "eoh": true, "bok": true,
	"faw": true, "sgo": true, "bda": true, "kpi": true, "htr": true, "kmo": true, "tcu": true, "jen": true, "ksc": true, "ylp": true, "nkm": true, "ghm": true, "ewb": true, "duk": true, "rtz": true, "sae": true, "cye": true, "sjo": true, "nko": true, "isv": true,
	"acm": true, "jay": true, "wdl": true, "lcy": true, "ddh": true, "mfe": true, "tki": true, "byi": true, "tda": true, "myz": true, "ojo": true, "awh": true, "uep": true, "bfi": true, "ypu": true, "mek": true, "lsu": true, "umr": true, "bge": true, "wdr": true,
	"ftm": true, "ltm": true, "laq": true, "vef": true, "wto": true, "ogt": true, "pbu": true, "kbr": true, "esd": true, "ugr": true, "kus": true, "iln": true, "oou": true, "mlo": true, "vim": true, "edc": true, "awy": true, "pui": true, "wob": true, "ltz": true,
	"lsp": true, "llr": true, "lkl": true, "cyb": true, "sgi": true, "oik": true, "ozl": true, "bpo": true, "hup": true, "syi": true, "duf": true, "mav": true, "rjo": true, "ksl": true, "ksa": true, "ufo": true, "tpe": true, "nay": true, "zoe": true, "ptn": true,
	"rtc": true, "ngp": true, "bye": true, "odp": true, "pey": true, "xya": true, "thc": true, "rza": true, "caw": true, "ubw": true, "oef": true, "ekl": true, "axw": true, "ijo": true, "ayg": true, "xah": true, "heq": true, "wnw": true, "lek": true, "uol": true,
	"ayr": true, "hoy": true, "rnp": true, "ukk": true, "wdo": true, "iez": true, "jow": true, "igy": true, "kod": true, "epf": true, "nps": true, "iit": true, "uxa": true, "eyr": true, "ivv": true, "iek": true, "hto": true, "dhu": true, "spy": true, "epw": true,
	"ceg": true, "pwi": true, "koe": true, "dbl": true, "pdo": true, "yuc": true, "ywr": true, "bbu": true, "lkw": true, "edh": true, "wnt": true, "urw": true, "zep": true, "kaf": true, "pax": true, "lcr": true, "xyb": true, "awr": true, "pfi": true, "xyr": true,
	"tyf": true, "inx": true, "dpl": true, "ynu": true, "pak": true, "fio": true, "yrh": true, "zul": true, "yke": true, "ndt": true, "nsg": true, "gsm": true, "anx": true, "rkw": true, "arz": true, "tdi": true, "mra": true, "rdc": true, "dsa": true, "liw": true,
	"aue": true, "bsa": true, "ygn": true, "keo": true, "stv": true, "sdr": true, "rez": true, "stg": true, "omr": true, "oxh": true, "nsq": true, "urh": true, "aef": true, "bmo": true, "dsw": true, "uza": true, "atz": true, "dok": true, "opf": true, "lbl": true,
	"vew": true, "uae": true, "aie": true, "ycr": true, "buy": true, "odf": true, "ytu": true, "wca": true, "wpo": true, "aou": true, "idh": true, "ogf": true, "gbi": true, "dsl": true, "ycy": true, "taz": true, "khi": true, "tvo": true, "jog": true, "poh": true,
	"pch": true, "yox": true, "ewf": true, "pgr": true, "asw": true, "nxe": true, "cdo": true, "baa": true, "tht": true, "iei": true, "dez": true, "yeb": true, "miq": true, "kfa": true, "ruk": true, "phn": true, "mbs": true, "sge": true, "chg": true, "vur": true,
	"rmf": true, "piv": true, "soz": true, "nku": true, "okr": true, "mwi": true, "fma": true, "sbr": true, "ghs": true, "ghw": true, "eui": true, "hfa": true, "opb": true, "whu": true, "bof": true, "kao": true, "shc": true, "ppy": true, "oaf": true, "kth": true,
	"ywh": true, "ewm": true, "zif": true, "oia": true, "dyk": true, "zod": true, "aip": true, "tuk": true, "oeh": true, "idm": true, "olw": true, "iku": true, "uop": true, "ylg": true, "epm": true, "mwa": true, "zou": true, "xma": true, "mfl": true, "hch": true,
	"ooh": true, "cky": true, "rsn": true, "oae": true, "irf": true, "xse": true, "oxc": true, "yae": true, "ziz": true, "ayc": true, "koc": true, "uev": true, "unz": true, "goy": true, "dcu": true, "iwe": true, "pni": true, "ius": true, "ibs": true, "bna": true,
	"tja": true, "eow": true, "oyn": true, "aot": true, "bhu": true, "uoy": true, "tno": true, "wte": true, "aep": true, "ctm": true, "eae": true, "lni": true, "exf": true, "uvu": true, "wsm": true, "wsp": true, "uom": true, "lts": true, "ntz": true, "tey": true,
	"ssr": true, "oyd": true, "urz": true, "acn": true, "gya": true, "utk": true, "yls": true, "rnc": true, "tgl": true, "eln": true, "lfh": true, "wof": true, "oif": true, "lna": true, "dey": true, "ghn": true, "fto": true, "ayp": true, "upm": true, "aib": true,
	"agd": true, "jat": true, "pfo": true, "wow": true, "tqu": true, "rdy": true, "hda": true, "rnn": true, "ipf": true, "yof": true, "eyp": true, "maa": true, "zec": true, "uim": true, "mmy": true, "woe": true, "kka": true, "yew": true, "tiw": true, "iby": true,
	"hoh": true, "edy": true, "llg": true, "orz": true, "iis": true, "uon": true, "kut": true, "yoh": true
}

const HOMOGLYPHS: Dictionary = {
	"a": "A₳卂@4ΑАᎪᗅᴀꓮꭺＡ𐊠𖽀𝐀𝐴𝑨𝒜𝓐𝔄𝔸𝕬𝖠𝗔𝘈𝘼𝙰𝚨𝛢𝜜𝝖𝞐aɑαа⍺ａ𝐚𝑎𝒂𝒶𝓪𝔞𝕒𝖆𝖺𝗮𝘢𝙖𝚊𝛂𝛼𝜶𝝰𝞪",
	"b": "B乃฿₿bʙɓ6bƄЬᏏᑲᖯｂ𝐛𝑏𝒃𝒷𝓫𝔟𝕓𝖇𝖻𝗯𝘣𝙗𝚋ʙΒВвᏴᏼᗷᛒℬꓐꞴＢ𐊂𐊡𐌁𝐁𝐁𝑩𝒃𝓑𝔅𝔹𝕭𝖡𝗕𝘉𝘽𝙱𝚩𝛣𝜝𝝗𝞑",
	"c": "C匚⟨⟪⟮₵¢ɔ<[{(ccϲсᴄⅽⲥꮯｃ𐐽𝐜𝑐𝒄𝒸𝓬𝔠ς𝕔𝖈𝖼𝗰𝘤𝙘𝚌ϹСᏟᑕℂℭⅭ⊂Ⲥ⸦ꓚＣ𐊢𐌂𐐕𐔜𑣩𑣲𝐂𝐶𝑪𝒞𝓒𝕮𝖢𝗖𝘊𝘾𝙲🝌",
	"d": "DᗪĐ0OdԁᏧᑯⅆⅾꓒｄ𝐝𝑑𝒅𝒹𝓭𝔡𝕕𝖉𝖽𝗱𝘥𝙙𝚍ᎠᗞᗪᴅⅅⅮꓓꭰＤ𝐃𝐷𝑫𝒟𝓓𝔇𝔻𝕯𝖣𝗗𝘋𝘿𝙳",
	"e": "E乇3eеҽ℮ℯⅇꬲｅ𝐞𝑒𝒆𝓮𝔢𝕖𝖊𝖾𝗲𝘦𝙚𝚎ΕЕᎬᴇℰ⋿ⴹꓰꭼＥ𝐄𝐸𝑬𝒜𝓔𝔈𝔼𝕰𝖤𝗘𝘌𝙀𝙴𝚬𝛦𝜠𝝚𝞔",
	"f": "F千fſϝքẝꞙꬵｆ𝐟𝑓𝒇𝒻𝓯𝔣𝕗𝖋𝖿𝗳𝘧𝙛𝚏𝟋ϜᖴℱꓝꞘＦ𝐅𝐹𝑭𝓕𝔉𝔽𝕱𝖥𝗙𝘍𝙁𝙵𝟊",
	"g": "GᎶgƍɡցᶃℊｇ𝐠𝑔𝒈𝓰𝔤𝕘𝖌𝗀𝗴𝘨𝙜𝚐ɢԌԍᏀᏳᏻꓖꮐＧ𝐆𝐺𝑮𝒢𝓖𝔊𝔾𝕲𝖦𝗚𝘎𝙂𝙶",
	"h": "HⱧ卄hһհᏂℎｈ𝐡𝒉𝒽𝓱𝔥𝕙𝖍𝗁𝗵𝘩𝙝𝚑ʜΗНнᎻᕼℋℌℍⲎꓧꮋＨ𝐇𝐻𝑯𝓗𝕳𝖧𝗛𝘏𝙃𝙷𝚮𝛨𝜢𝝜𝞖",
	"i": "I丨ł1il|ıƖǀɩɪ˛ͺΙιІіӀӏ׀וןا١۱ߊᎥᛁιℐℑℓℹⅈⅠⅰⅼ∣⍳⏽Ⲓⵏꓲꙇꭵﺍﺎ１Ｉｉｌ￨𐊊𐌉𐌠𑣃𖼨𝐈𝐢𝐥𝐼𝑖𝑙𝑰𝒊𝒍𝒾𝓁𝓘𝓲𝓵𝔦𝔩𝕀𝕚𝕝𝕴𝖎𝖑𝖨𝗂𝗅𝗜𝗶𝗹𝘐𝘪𝘭𝙄𝙞𝙡𝙸𝚒𝚕𝚤𝚰𝛊𝛪𝜄𝜤𝜾𝝞𝝸𝞘𝞲𝟏𝟙𝟣𝟭𝟷",
	"j": "Jﾌ7jϳјⅉｊ𝐣𝑗𝒋𝒿𝓳𝔧𝕛𝖏𝗃𝗷𝘫𝙟𝚓ͿЈᎫᒍᴊꓙꞲꭻＪ𝐉𝐽𝑱𝒥𝓙𝔍𝕁𝕵𝖩𝗝𝘑𝙅𝙹",
	"k": "K₭kҜｋ𝐤𝑘𝒌𝓀𝓴𝔨𝕜𝖐𝗄𝗸𝘬𝙠𝚔ΚКᏦᛕKⲔꓗＫ𝐊𝐾𝑲𝒦𝓚𝔎𝕂𝕶𝖪𝗞𝘒𝙆𝙺𝚱𝛫𝜥𝝟𝞙",
	"l": "LㄥⱠʟᏞᒪℒⅬⳐⳑꓡꮮＬ𝐋𝐿𝑳𝓛𝔏𝕃𝕷𝖫𝗟𝘓𝙇𝙻1Iil|ıƖǀɩɪ˛ͺΙιІіІλׂוןا١١٠ߊᎥᛁιℐℑℓℓⅈⅠⅰⅼ∣⍳⏽Ⲓⵏꓲꙇꭵﺍﺎ１Ｉｉｌ￨𐊊𐌉𐌠𫣃𖼨𝐈𝐢𝐥𝐼𝑖𝑙𝑰𝒊𝒍𝒾𝓁𝓘𝓲𝓵𝔦𝔩𝕀𝕚𝕝𝕴𝖎𝖑𝖨𝗂𝒍𝗜𝗶𝗹𝘐𝘪𝘭𝙄𝙞𝙡𝙸𝚒𝚕𝚤𝚰𝛊𝛪𝜄𝜆𝜾𝝞𝝸𝞘𝞲𝟏𝟙𝟣𝟭𝟯",
	"m": "M爪₥ｍΜϺМᎷᗰᛖℳⅯⲘꓟＭ𝐌𝑀𝑴𝓜𝔐𝕄𝕸𝖬𝗠𝘔𝙈𝙼𝚳𝛭𝜧𝝡𝞛",
	"n": "N几₦nոռｎ𝐧𝑛𝒏𝒩𝓷𝔫𝕟𝖓𝗇𝗻𝘯𝙣𝚗ɴΝℕⲚꓠＮ𝐍𝑁𝑵𝒩𝓝𝔑𝕹𝖭𝗡𝘕𝙉𝙽𝚴𝛮𝜨𝝢𝞜",
	"o": "OㄖØ0OoΟοσОоՕօסه٥ھہە۵߀००੦૦ଠ୦௦ం౦ಂ೦ംഠ൦ං०໐ဝ၀ჿዐᴏᴑℴⲞⲟⵔ〇ꓳꬽﮦﮧﮨﮩﮪﮫﮬﮭﻩﻪﻫﻬ０Ｏｏ𐊒𐊫𐐄𐐬𐓂𐓪𐔖𑓐𑢵𑣈𑣗𑣠𝐎𝐨𝑂𝑜𝑶𝒐𝒪𝓞𝓸𝔒𝔬𝕆𝕠𝕺𝖔𝖮𝗈𝗢𝗼𝘖𝘰𝙊𝙤𝙾𝚘𝚶𝛐𝛔𝛰𝜊𝜎𝜪𝝄𝝈𝝤𝝾𝞂𝞞𝞸𝞼𝟎𝟘𝟢𝟬𝟶",
	"p": "P卩₱9pρϱр⍴ⲣｐ𝐩𝑝𝒑𝓅𝓹𝔭𝕡𝖕𝗉𝗽𝘱𝙥𝚙𝛒𝛠𝜌𝜚𝝆𝝔𝞀𝞎𝞺𝟠ΡРᏢᑭᴘᴩℙⲢꓑꮲＰ𝐏𝑃𝑷𝒫𝓟𝔓𝕻𝖯𝗣𝘗𝙋𝙿𝚸𝛲𝜬𝝦𝞠",
	"q": "QҨ9ℚqԛգզｑ𝐪𝑞𝒒𝓆𝓺𝔮𝕢𝖖𝗊𝗾𝘲𝙦𝚚ⵕＱ𝐐𝑄𝑸𝒬𝓠𝔔𝕼𝖰𝗤𝘘𝙌𝚀",
	"r": "R尺Ɽ7Ʀrгᴦⲅꭇꭈꮁｒ𝐫𝑟𝒓𝓇𝓻𝔯𝕣𝖗𝗋𝗿𝘳𝙧𝚛ʀᎡᏒᖇᚱℛℜℝꓣꭱꮢＲ𝐑𝑅𝑹𝒜𝓡𝕽𝖱𝗥𝘙𝙍𝚁",
	"s": "S丂₴53Ѕsƽѕꜱꮪｓ𝐬𝑠𝒔𝓈𝓼𝔰𝕤𝖘𝗌𝓈𝘴𝙨𝚜ՏᏕᏚꓢＳ𝐒𝑆𝑺𝒮𝓢𝔖𝕊𝕾𝖲𝗦𝘚𝙎𝚂",
	"t": "Tㄒ₮7ΤτТtｔ𝐭𝑡𝒕𝓉𝓽𝔱𝕥𝖙𝗍𝘁𝘵𝙩𝚝тᎢᴛ⊤⟙ⲦꓔꭲＴ𝐓𝑇𝑻𝒯𝓣𝔗𝕋𝕿𝖳𝗧𝘛𝙏𝚃𝚻𝛕𝛵𝜏𝜯𝝉𝝩𝞃𝞣𝞽",
	"u": "UɄㄩ¿⏑ŪūǓǔŬŭÚúÛûŨũŰűüÜùÙǕǖǛǜʉǗǘŮůʋǙǚŲųʊVvuʋυսᴜꞟꭎꭒｕ𝐮𝑢𝒖𝓊𝓾𝔲𝕦𝖚𝗎𝘂𝘶𝙪𝚞𝛖𝜐𝝊𝞄𝞾Սሀᑌ∪⋃ꓴＵ𝐔𝑈𝑼𝒰𝓤𝔘𝕌𝖀𝖴𝗨𝘜𝙐𝚄",
	"v": "Vᐯvνѵטᴠⅴ∨⋁ꮩｖ𝐯𝑣𝒗𝓋𝓿𝔳𝕧𝖛𝗏𝘃𝘷𝙫𝚟𝛎𝜈𝝂𝞼𝞶Ѵ٧۷ᏙᐯⅤⴸꓦꛟＶ𝐕𝑉𝑽𝒱𝓥𝔙𝕍𝖁𝖵𝗩𝘝𝙑𝚅",
	"w": "W山₩wɯѡԝաᴡꮃｗ𝐰𝑤𝒘𝓌𝔀𝔴𝕨𝖜𝗐𝘄𝘸𝙬𝚠ԜᎳᏔꓪＷ𝐖𝑊𝑾𝒲𝓦𝔚𝕎𝖂𝖶𝗪𝘞𝙒𝚆",
	"x": "XӾx乂×хᕁᕽ᙮ⅹ⤫⤬⨯ｘ𝐱𝑥𝒙𝓍𝔁𝔵𝕩𝖝𝗑𝘅𝘹𝙭𝚡ΧΧ᙭ᚷⅩ╳ⲬⵝꓫꞳＸ𝐗𝑋𝑿𝒳𝓧𝔛𝕏𝖃𝖷𝗫𝘟𝙓𝚇𝚾𝛸𝜲𝝬𝞦",
	"y": "Y¥Ɏyɣㄚʏγуүყᶌỿℽꭚｙ𝐲𝑦𝒚𝓎𝔂𝔶𝕪𝖞𝗒𝘆𝘺𝙮𝚢𝛄𝛾𝜸𝝲𝞬ΥϒУҮᎩᎽⲨꓬＹ𝐘𝑌𝒀𝒴𝓨𝔜𝕐𝖄𝖸𝗬𝘠𝙔𝚈𝚼𝛶𝜰𝝪𝞤",
	"z": "ZΖzⱫ乙zⱫ乙ᴢꮓｚ𝐳𝑧𝒛𝓏𝔃𝔷𝕫𝖟𝗓𝘇𝘻𝙯𝚣ᏃℤℨꓜＺ𝐙𝑍𝒁𝒵𝓩𝔚𝕐𝖹𝗭𝘡𝙕𝚉𝚭𝛧𝜡𝝛𝞕"
}

static func _strip_rich_text(text: String) -> String:
	var regex = RegEx.new()
	regex.compile("\\[[^\\]]*\\]|<[^>]*>")
	return regex.replace_all(text, "", true)

static func _check_trigram(text: String, index: int, banned_word: String) -> bool:
	var character = text[index]
	if index + 2 < text.length():
		var trigram_check = character + text[index + 1] + text[index + 2]
		trigram_check = trigram_check.to_lower()
		var entirely_composed_of_invalid_letters = true
		for c in trigram_check:
			if not banned_word.contains(c):
				entirely_composed_of_invalid_letters = false
				break
		if not entirely_composed_of_invalid_letters:
			if TRIGRAMS.has(trigram_check):
				return true
	if index - 2 >= 0 and text.length() >= 3:
		var trigram_check = text[index - 2] + text[index - 1] + character
		trigram_check = trigram_check.to_lower()
		var entirely_composed_of_invalid_letters = true
		for c in trigram_check:
			if not banned_word.contains(c):
				entirely_composed_of_invalid_letters = false
				break
		if not entirely_composed_of_invalid_letters:
			if TRIGRAMS.has(trigram_check):
				return true
	if index - 1 >= 0 and index + 1 < text.length():
		var trigram_check = text[index - 1] + character + text[index + 1]
		trigram_check = trigram_check.to_lower()
		var entirely_composed_of_invalid_letters = true
		for c in trigram_check:
			if not banned_word.contains(c):
				entirely_composed_of_invalid_letters = false
				break
		if not entirely_composed_of_invalid_letters:
			if TRIGRAMS.has(trigram_check):
				return true
	return false

static func _check_homoglyph(character: String, text_element: String) -> bool:
	if character == text_element:
		return true
	if HOMOGLYPHS.has(character):
		return HOMOGLYPHS[character].contains(text_element)
	return character == text_element

static func get_blacklisted(name: String, blacklist: Array, strip_rich_text: bool = false) -> Dictionary:
	if strip_rich_text:
		name = _strip_rich_text(name)
	for word in blacklist:
		if word.is_empty():
			continue
		var state = 0
		for index in range(name.length()):
			var element = name[index]
			var character = word[state]
			if _check_homoglyph(character, element) and not _check_trigram(name, index, word):
				state += 1
			elif _check_trigram(name, index, word):
				if state > 0:
					state -= 1
			if state == word.length():
				return {"found": true, "filtered": word}
	return {"found": false, "filtered": ""}