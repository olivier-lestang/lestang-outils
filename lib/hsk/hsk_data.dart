/* The vocabulary of the HSK 3.0, the official word lists of the 2021
   standard ( GF 0025-2021 ): seven constants, one per tab of the screen,
   one word per line, the simplified hanzi, a tab, the pinyin reading, a
   tab, the radical of the first character of the word, a tab, then the
   English meaning ( CC-CEDICT, CC BY-SA 4.0, via the
   complete-hsk-vocabulary repository of drkameleon, licence MIT; the
   lists of words themselves are facts ). A word with several readings
   keeps its everyday form, the first lowercase reading of the source;
   only the proper nouns keep their capital, because the first form of
   the dictionary is often the surname reading ( Bai for 白, San for
   三 ) that the list does not want. The last constant gathers the
   words of the three advanced levels, the seventh list of the source
   lumps levels 7, 8 and 9 together.
   SPDX-License-Identifier: MIT. */

/* one class per word: the hanzi, its pinyin, its radical, its meaning */
class HskWord {
  final String hanzi;
  final String pinyin;
  final String radical;
  final String meaning;
  const HskWord(this.hanzi, this.pinyin, this.radical, this.meaning);
}

const hsk1Str = '''
爱	ài	爫	to love; to be fond of; to like; affection; to be inclined (to do sth); to tend to (happen)
爱好	ài hào	爫	to like; to be fond of; to take pleasure in; to be keen on; interest; hobby
八	bā	八	eight; 8
爸	bà	父	father; dad; pa
爸爸	bà ba	父	(coll.) father; dad
吧	bā	口	bar (loanword) (serving drinks, or providing Internet access etc); to puff (on a pipe etc); (onom.) bang
白	bái	白	white; snowy; pure
白天	bái tiān	白	daytime; during the day; day
百	bǎi	白	hundred; numerous; all kinds of
班	bān	王	team; class; grade; (military) squad; work shift
半	bàn	十	half; semi-; incomplete
半年	bàn nián	十	half a year
半天	bàn tiān	十	half of the day; a long time; quite a while
帮	bāng	巾	old variant of 帮
帮忙	bāng máng	巾	to help; to lend a hand; to do a favor
包	bāo	勹	to cover; to wrap; to hold
包子	bāo zi	勹	bao (steamed stuffed bun)
杯	bēi	木	cup; trophy cup; classifier for certain containers of liquids: glass, cup
杯子	bēi zi	木	cup; glass
北	běi	匕	north; (classical) to be defeated
北边	běi biān	匕	north; north side; northern part
北京	Běi jīng	匕	Beijing, capital of the People's Republic of China
本	běn	木	root; stem; origin
本子	běn zi	木	book; notebook; Japanese-style self-published comic (esp. an erotic one), aka "dōjinshi"
比	bī	比	euphemistic variant of 屄
别	bié	刂	to leave; to part (from); (literary) to differentiate; to distinguish; (bound form) other; another; different
别的	bié de	刂	else; other
别人	bié ren	刂	other people; others; other person
病	bìng	疒	illness; disease; to fall ill
病人	bìng rén	疒	sick person; patient; invalid
不	bù	一	no; not so; (bound form) not; un-
不大	bù dà	一	not very; not too; not often
不对	bù duì	一	incorrect; wrong; amiss
不客气	bù kè qi	一	you're welcome; don't mention it; impolite
不用	bù yòng	一	need not
菜	cài	艹	dish (type of food); vegetable; cuisine
茶	chá	艹	tea; tea plant
差	chā	工	difference; discrepancy; (math.) difference (amount remaining after a subtraction); (literary) a little; somewhat; slightly
常	cháng	巾	always; ever; often
常常	cháng cháng	巾	frequently; often
唱	chàng	口	to sing; to call loudly; to chant
唱歌	chàng gē	口	to sing a song
车	chē	车	car; vehicle; machine
车票	chē piào	车	ticket (for a bus or train)
车上	chē shàng	车	Car
车站	chē zhàn	车	rail station; bus stop
吃	chī	口	to eat; to consume; to eat at (a cafeteria etc); to eradicate; to destroy
吃饭	chī fàn	口	to have a meal; to eat; to make a living
出	chū	凵	to go out; to come out; to occur
出来	chū lái	凵	to come out; to appear; to arise
出去	chū qù	凵	to go out
穿	chuān	穴	to wear; to put on; to dress
床	chuáng	广	bed; couch; classifier for beds
次	cì	欠	next in sequence; second; the second (day, time etc)
从	cóng	人	variant of 从
错	cuò	钅	mistake; wrong; bad
打	dá	扌	dozen (loanword)
打车	dǎ chē	扌	to take a taxi (in town); to hitch a lift
打电话	dǎ diàn huà	扌	to make a telephone call
打开	dǎ kāi	扌	to open; to show (a ticket); to turn on
打球	dǎ qiú	扌	to play ball; to play with a ball
大	dà	大	big; large; great; older (than another person); eldest (as in 姐)
大学	dà xué	大	university; college
大学生	dà xué shēng	大	university student; college student
到	dào	刂	to reach; to arrive; to leave for; to go to; to (a place); until (a time); up to (a point)
地	de	土	-ly; structural particle: used before a verb or adjective, linking it to preceding modifying adverbial adjunct
地点	dì diǎn	土	place; site; location
地方	dì fāng	土	region; regional (away from the central administration); local
地上	dì shang	土	on the ground; on the floor
地图	dì tú	土	map
的	de	白	of; ~'s (possessive particle); (used after an attribute); (used to form a nominal expression)
得到	dé dào	彳	to get; to obtain; to receive
等	děng	⺮	class; rank; grade
弟	dì	弓	younger brother; junior male; I (modest word in letter)
弟弟	dì di	弓	younger brother
第	dì	⺮	(prefix indicating ordinal number, as in 六 "sixth"); (literary) grades in which successful candidates in the imperial examinations were placed; (old) residence of a high official
第二	dì èr	⺮	second; number two; next
点	diǎn	灬	point; dot; drop
电	diàn	曰	lightning; electricity; electric (bound form)
电话	diàn huà	曰	telephone; phone call; phone number
电脑	diàn nǎo	曰	computer
电视	diàn shì	曰	television; TV
电视机	diàn shì jī	曰	television set
电影	diàn yǐng	曰	movie; film
电影院	diàn yǐng yuàn	曰	cinema; movie theater
东	dōng	一	east; host (i.e. sitting on east side of guest); landlord
东边	dōng bian	一	east; east side; eastern part
东西	dōng xī	一	east and west
动	dòng	力	(of sth) to move; to set in movement; to displace
动作	dòng zuò	力	movement; motion; action; to act; to move
都	dōu	阝	all; both; entirely; (used for emphasis) even; already
读	dòu	讠	comma; phrase marked by pause
读书	dú shū	讠	to read a book; to study; to attend school
对	duì	寸	right; correct; towards; at; for; concerning; regarding
对不起	duì bu qǐ	寸	I'm sorry; excuse me; I beg your pardon; to let (sb) down; to disappoint
多	duō	夕	many; much; too many; in excess; (after a numeral) ... odd
多少	duō shǎo	夕	number; amount; somewhat
饿	è	饣	to be hungry; hungry; to starve (sb)
儿子	ér zi	儿	son
二	èr	二	two; 2; (Beijing dialect) stupid
饭	fàn	饣	cooked rice; meal; (loanword) fan
饭店	fàn diàn	饣	restaurant; hotel
房间	fáng jiān	户	room
房子	fáng zi	户	house; building (single- or two-story); apartment
放	fàng	攵	to put; to place; to release
放假	fàng jià	攵	to have a holiday or vacation
放学	fàng xué	攵	to dismiss students at the end of the school day
飞	fēi	飞	to fly
飞机	fēi jī	飞	airplane
非常	fēi cháng	非	very; really; unusual; extraordinary
分	fēn	刀	to divide; to separate; to distribute; to allocate; to distinguish (good and bad)
风	fēng	风	wind; news; style
干	gān	十	old variant of 干
干净	gān jìng	十	clean; neat
干什么	gàn shén me	十	what are you doing?; what's he up to?
高	gāo	高	high; tall; above average
高兴	gāo xìng	高	happy; glad; willing (to do sth)
告诉	gào sù	口	to press charges; to file a complaint
哥	gē	口	elder brother
哥哥	gē ge	口	older brother
歌	gē	欠	song; to sing
个	gě	丨	used in 自个儿
给	gěi	纟	to; for; for the benefit of
跟	gēn	足	heel; to follow closely; to go with
工人	gōng rén	工	worker
工作	gōng zuò	工	to work; (of a machine) to operate; job
关	guān	丷	mountain pass; to close; to shut; to turn off; to confine; to lock (sb) up; to shut (sb in a room, a bird in a cage etc)
关上	guān shàng	丷	to close (a door); to turn off (light, electrical equipment etc)
贵	guì	贝	expensive; noble; precious
国	guó	囗	country; nation; state; (bound form) national
国家	guó jiā	囗	country; nation; state
国外	guó wài	囗	abroad; external (affairs); overseas
过	guò	辶	to cross; to go over; to pass (time)
还	hái	辶	still; still in progress; still more
还是	hái shi	辶	still (as before); had better; unexpectedly
还有	hái yǒu	辶	furthermore; in addition; still
孩子	hái zi	子	child
汉语	Hàn yǔ	氵	Chinese language
汉字	hàn zì	氵	Chinese character; Japanese: kanji; Korean: hanja
好	hǎo	女	good; appropriate; proper; all right!
好吃	hǎo chī	女	tasty; delicious
好看	hǎo kàn	女	good-looking; nice-looking; good (of a movie, book, TV show etc)
好听	hǎo tīng	女	pleasant to hear
好玩儿	hǎo wán r	女	erhua variant of 好玩; amusing; fun
号	háo	口	roar; cry
喝	hē	口	to drink; variant of 嗬
和	hé	口	old variant of 和
很	hěn	彳	(adverb of degree); quite; very
后	hòu	口	empress; queen; (archaic) monarch
后边	hòu bian	口	the back; the rear; the last bit; behind; near the end; at the back; later; afterwards
后天	hòu tiān	口	the day after tomorrow; life after birth (the period in which one develops through experiences, contrasted with 天); acquired (not innate or congenital)
花	huā	艹	flower; blossom; fancy pattern
话	huà	讠	dialect; language; spoken words
坏	huài	土	bad; spoiled; broken
回	huí	囗	to circle; to go back; to turn around
回答	huí dá	囗	to reply; to answer; reply; answer
回到	huí dào	囗	to return to
回家	huí jiā	囗	to return home
回来	huí lai	囗	to return; to come back
回去	huí qu	囗	to return; to go back
会	huì	人	can; to have the skill; to know how to; to be likely to; to be sure to; to meet; to get together
火车	huǒ chē	火	train
机场	jī chǎng	木	airport; airfield; (slang) service provider for Shadowsocks or similar software for circumventing Internet censorship
机票	jī piào	木	air ticket; passenger ticket
鸡蛋	jī dàn	鸟	(chicken) egg; hen's egg
几	jī	几	small table
记	jì	讠	to record; to note; to memorize
记得	jì de	讠	to remember
记住	jì zhu	讠	to remember; to bear in mind; to learn by heart
家	jiā	宀	used in 家伙 and 家俱
家里	jiā lǐ	宀	home
家人	jiā rén	宀	family member; (old) servant
间	jiān	门	between; among; within a definite time or space
见	jiàn	见	to see; to meet; to appear (to be sth)
见面	jiàn miàn	见	to meet; to see each other
叫	jiào	口	to shout; to call; to order
教	jiāo	攵	to teach
教学楼	jiào xué lóu	攵	teaching block; school building
介绍	jiè shào	人	to introduce (sb to sb); to give a presentation; to present (sb for a job etc)
姐	jiě	女	older sister
姐姐	jiě jie	女	older sister
今年	jīn nián	人	this year
今天	jīn tiān	人	today; at the present; now
进	jìn	辶	to go forward; to advance; to go in
进来	jìn lái	辶	to come in
进去	jìn qù	辶	to go in
九	jiǔ	乙	nine; 9
就	jiù	尢	(after a suppositional clause) in that case; then; (after a clause of action) as soon as; immediately after; (same as 是) merely; nothing else but; simply; just; precisely; exactly
觉得	jué de	见	to think that ...; to feel that ...; to feel (uncomfortable etc)
开	kāi	廾	to open (transitive or intransitive); (of ships, vehicles, troops etc) to start; to turn on; to put in operation; to operate; to run
开车	kāi chē	廾	to drive a car
开会	kāi huì	廾	to hold a meeting; to attend a meeting
开玩笑	kāi wán xiào	廾	to play a joke; to make fun of; to joke
看	kān	目	to look after; to take care of; to watch
看病	kàn bìng	目	to visit a doctor; to see a patient
看到	kàn dào	目	to see
看见	kàn jiàn	目	to see; to catch sight of
考	kǎo	耂	to beat; to hit; variant of 考
考试	kǎo shì	耂	to take an exam; exam
渴	kě	氵	thirsty
课	kè	讠	subject; course; class
课本	kè běn	讠	textbook
课文	kè wén	讠	text
口	kǒu	口	mouth; classifier for things with mouths (people, domestic animals, cannons, wells etc); classifier for bites or mouthfuls
块	kuài	土	lump; chunk; piece; classifier for pieces of cloth, cake, soap etc; (coll.) classifier for money and currency units
快	kuài	忄	rapid; quick; speed
来	lái	木	to come; (used as a substitute for a more specific verb); hither (directional complement for motion toward the speaker, as in 回来)
来到	lái dào	木	to arrive; to come
老	lǎo	老	prefix used before the surname of a person or a numeral indicating the order of birth of the children in a family or to indicate affection or familiarity; old (of people); venerable (person)
老人	lǎo rén	老	old man or woman; the elderly; one's aged parents or grandparents
老师	lǎo shī	老	teacher
了	le	亅	(completed action marker); (modal particle indicating change of state, situation now); (modal particle intensifying preceding clause)
累	lěi	糸	to accumulate; to involve or implicate (Taiwan pr. [lèi]); continuous
冷	lěng	冫	cold
里	lǐ	里	variant of 里
里边	lǐ bian	里	inside
两	liǎng	一	two; both; some
零	líng	雨	zero; nought; zero sign
六	liù	八	six; 6
楼	lóu	木	house with more than 1 story; storied building; floor
楼上	lóu shàng	木	upstairs; (Internet slang) previous poster in a forum thread
楼下	lóu xià	木	downstairs
路	lù	足	road; journey; route
路口	lù kǒu	足	crossing; intersection (of roads)
路上	lù shang	足	on the road; on a journey; road surface
妈	mā	女	ma; mom; mother
妈妈	mā ma	女	mama; mommy; mother
马路	mǎ lù	马	street; road
马上	mǎ shàng	马	at once; right away; immediately
吗	má	口	(coll.) what?
买	mǎi	大	to buy; to purchase
慢	màn	忄	slow
忙	máng	忄	busy; hurriedly; to hurry
毛	máo	毛	hair; feather; down
没	méi	氵	(negative prefix for verbs) have not; not
没关系	méi guān xi	氵	it doesn't matter
没什么	méi shén me	氵	nothing; it doesn't matter; it's nothing
没事儿	méi shì r	氵	to have spare time; free from work; it's not important
没有	méi yǒu	氵	haven't; hasn't; doesn't exist
妹	mèi	女	younger sister
妹妹	mèi mei	女	younger sister; young woman
门	mén	门	gate; door; gateway
门口	mén kǒu	门	doorway; gate
门票	mén piào	门	ticket (for theater, cinema etc)
们	men	亻	plural marker for pronouns, and nouns referring to individuals
米饭	mǐ fàn	米	(cooked) rice
面包	miàn bāo	面	bread
面条儿	miàn tiáo r	面	erhua variant of 面条; noodles
名字	míng zi	口	name (of a person or thing)
明白	míng bai	日	clear; obvious; unequivocal
明年	míng nián	日	next year
明天	míng tiān	日	tomorrow
拿	ná	手	old variant of 拿
哪	nǎ	口	how; which
哪儿	nǎ r	口	where?; wherever; anywhere; somewhere; (used in rhetorical questions) how can ...?; how could ...?
哪里	nǎ lǐ	口	where?; somewhere; anywhere
哪些	nǎ xiē	口	which ones?; who?; what?
那	nǎ	阝	variant of 哪
那边	nà bian	阝	over there; yonder
那儿	nà r	阝	there
那里	nà li	阝	there; that place
那些	nà xiē	阝	those
奶	nǎi	女	breast; milk; to breastfeed
奶奶	nǎi nai	女	(informal) grandma (paternal grandmother); (respectful) mistress of the house; (coll.) boobies
男	nán	田	male; Baron, lowest of five orders of nobility 位
男孩儿	nán hái r	田	erhua variant of 男孩; boy
男朋友	nán péng you	田	boyfriend
男人	nán rén	田	a man; a male; men
男生	nán shēng	田	schoolboy; male student; boy
南	nán	十	south
南边	nán bian	十	south; south side; southern part
难	nán	又	difficult (to...); problem; difficulty
呢	ne	口	particle indicating that a previously asked question is to be applied to the preceding word ("What about ...?", "And ...?"); particle for inquiring about location ("Where is ...?"); particle signaling a pause, to emphasize the preceding words and allow the listener time to take them on board ("ok?", "are you with me?")
能	néng	⺼	can; to be able to; might possibly
你	nǐ	亻	you (informal, as opposed to courteous 您)
你们	nǐ men	亻	you (plural)
年	nián	干	year
您	nín	心	you (courteous, as opposed to informal 你)
牛奶	niú nǎi	牛	cow's milk
女	nǚ	女	female; woman; daughter
女儿	nǚ ér	女	daughter
女孩儿	nǚ hái r	女	erhua variant of 女孩; girl
女朋友	nǚ péng you	女	girlfriend
女人	nǚ rén	女	woman
女生	nǚ shēng	女	schoolgirl; female student; girl
旁边	páng biān	方	side; adjacent place
跑	páo	足	(of an animal) to paw (the ground)
朋友	péng you	月	friend
票	piào	示	ticket; ballot; banknote
七	qī	一	seven; 7
起	qǐ	走	to rise; to raise; to get up
起床	qǐ chuáng	走	to get out of bed; to get up
起来	qǐ lai	走	to stand up; to get up; also pr. [qǐ lái]
汽车	qì chē	氵	car; automobile; bus
前	qián	刂	front; forward; ahead
前边	qián bian	刂	front; the front side; in front of
前天	qián tiān	刂	the day before yesterday
钱	qián	钅	coin; money; unit of weight, one tenth of a tael 两
钱包	qián bāo	钅	purse; wallet
请	qǐng	讠	to ask; to invite; please (do sth)
请假	qǐng jià	讠	to request leave of absence
请进	qǐng jìn	讠	"please come in"
请问	qǐng wèn	讠	Excuse me, may I ask...?
请坐	qǐng zuò	讠	please, have a seat
球	qiú	王	ball; sphere; globe
去	qù	厶	to go; to go to (a place); (of a time etc) last
去年	qù nián	厶	last year
热	rè	灬	to warm up; to heat up; hot (of weather)
人	rén	人	person; people
认识	rèn shi	讠	to know; to recognize; to be familiar with
认真	rèn zhēn	讠	conscientious; earnest; serious
日	rì	日	sun; day; date, day of the month
日期	rì qī	日	date
肉	ròu	肉	meat; flesh; pulp (of a fruit)
三	sān	一	three; 3
山	shān	山	mountain; hill; (coll.) small bundle of straw for silkworms to spin cocoons on
商场	shāng chǎng	口	shopping mall; shopping center; department store
商店	shāng diàn	口	store; shop
上	shǎng	一	used in 上声
上班	shàng bān	一	to go to work; to be on duty; to start work
上边	shàng bian	一	the top; above; overhead
上车	shàng chē	一	to get on or into (a bus, train, car etc)
上次	shàng cì	一	last time
上课	shàng kè	一	to go to class; to attend class; to go to teach a class
上网	shàng wǎng	一	to go online; to connect to the Internet; (of a document etc) to be uploaded to the Internet
上午	shàng wǔ	一	morning
上学	shàng xué	一	to go to school; to attend school
少	shǎo	小	few; less; to lack
身上	shēn shang	身	on the body; at hand; among
身体	shēn tǐ	身	the body; one's health; in person
什么	shén me	亻	what?; something; anything
生病	shēng bìng	生	to fall ill
生气	shēng qì	生	to get angry; to take offense; angry
生日	shēng rì	生	birthday
十	shí	十	ten; 10
时候	shí hou	日	time; length of time; moment
时间	shí jiān	日	time; period
事	shì	亅	matter; thing; item
试	shì	讠	to test; to try; experiment
是	shì	日	to be (followed by substantives only); correct; right; true; (respectful acknowledgement of a command) very well
是不是	shì bù shì	日	is or isn't; yes or no; whether or not
手	shǒu	手	hand; (formal) to hold; person engaged in certain types of work
手机	shǒu jī	手	cell phone; mobile phone
书	shū	丨	book; letter; document
书包	shū bāo	丨	schoolbag; satchel; bookbag
书店	shū diàn	丨	bookstore
树	shù	木	tree; to cultivate; to set up
谁	shéi	讠	who; also pr. [shuí]
水	shuǐ	水	water; river; liquid
水果	shuǐ guǒ	水	fruit
睡	shuì	目	to sleep; to lie down
睡觉	shuì jiào	目	to go to bed; to sleep
说	shuì	讠	to persuade
说话	shuō huà	讠	to speak; to say; to talk
四	sì	囗	four; 4
送	sòng	辶	to send; to deliver; to transmit; to give (as a present); to see (sb) off
岁	suì	山	variant of 岁, year; years old
他	tā	亻	he; him (used for either sex when the sex is unknown or unimportant); (used before sb's name for emphasis); (used as a meaningless mock object)
他们	tā men	亻	they
她	tā	女	she
她们	tā men	女	they; them (for females)
太	tài	大	highest; greatest; too (much)
天	tiān	大	day; sky; heaven
天气	tiān qì	大	weather
听	yǐn	口	smile (archaic)
听到	tīng dào	口	to hear
听见	tīng jiàn	口	to hear
听写	tīng xiě	口	(of a pupil) to write down (in a dictation exercise); dictation; (music) to transcribe by ear
同学	tóng xué	口	to study at the same school; fellow student; classmate
图书馆	tú shū guǎn	囗	library
外	wài	夕	outside; in addition; foreign
外边	wài bian	夕	outside; outer surface; abroad
外国	wài guó	夕	foreign (country)
外语	wài yǔ	夕	foreign language
玩儿	wán r	王	to play; to have fun; to hang out
晚	wǎn	日	evening; night; late
晚饭	wǎn fàn	日	evening meal; dinner; supper
晚上	wǎn shang	日	evening; night; in the evening
网上	wǎng shàng	网	online
网友	wǎng yǒu	网	online friend; Internet user
忘	wàng	心	to forget; to overlook; to neglect
忘记	wàng jì	心	to forget
问	wèn	门	to ask; to inquire
我	wǒ	戈	I; me; my
我们	wǒ men	戈	we; us; ourselves
五	wǔ	二	five; 5
午饭	wǔ fàn	十	lunch
洗	xǐ	氵	to wash; to bathe; to develop (photographs); to shuffle (cards etc)
洗手间	xǐ shǒu jiān	氵	toilet; lavatory; washroom
喜欢	xǐ huan	口	to like; to be fond of
西	xī	西	west
西边	xī biān	西	west; west side; western part
下	xià	一	down; downwards; below
下班	xià bān	一	to finish work; to get off work
下边	xià bian	一	under; the underside; below
下车	xià chē	一	to get off or out of (a bus, train, car etc)
下次	xià cì	一	next time
下课	xià kè	一	to finish class; to get out of class; (fig.) (esp. of a sports coach) to be dismissed
下午	xià wǔ	一	afternoon; p.m.
下雨	xià yǔ	一	to rain
先	xiān	儿	early; prior; former
先生	xiān sheng	儿	teacher; gentleman; sir; mister (Mr.); husband
现在	xiàn zài	王	now; at present; at the moment
想	xiǎng	心	to think (about); to think of; to devise; to think (that); to believe (that)
小	xiǎo	小	small; tiny; few
小孩儿	xiǎo hái r	小	erhua variant of 小孩; child
小姐	xiǎo jie	小	young lady; miss; (slang) prostitute
小朋友	xiǎo péng yǒu	小	child
小时	xiǎo shí	小	hour
小学	xiǎo xué	小	elementary school; primary school
小学生	xiǎo xué shēng	小	primary school student; schoolchild; (fig.) beginner
笑	xiào	⺮	old variant of 笑
写	xiě	冖	to write
谢谢	xiè xie	讠	to thank; thanks; thank you
新	xīn	斤	new; newly; meso- (chemistry)
新年	xīn nián	斤	New Year
星期	xīng qī	日	week; day of the week; Sunday
星期日	Xīng qī rì	日	Sunday
星期天	Xīng qī tiān	日	Sunday
行	háng	行	row; line; commercial firm
休息	xiū xi	亻	rest; to rest
学	xué	子	to learn; to study; to imitate
学生	xué sheng	子	student; schoolchild
学习	xué xí	子	to learn; to study
学校	xué xiào	子	school
学院	xué yuàn	子	college; educational institute; school
要	yāo	覀	(bound form) to demand; to coerce
也	yě	乚	(adverb) also; both ... and ... (before predicates only); (literary) particle having functions similar to 啊
页	xié	页	head
爷爷	yé ye	父	(coll.) father's father; paternal grandfather
一	yī	一	one; single; a (article)
一半	yī bàn	一	half
一边	yī biān	一	one side; either side; on the one hand
一点儿	yī diǎn r	一	erhua variant of 一点; a bit; a little bit; (used in negative expressions) (not) the least bit
一会儿	yī huì r	一	a moment; a while; in a moment
一块儿	yī kuài r	一	erhua variant of 一块; a piece; a chunk; (coll.) one yuan; one dollar
一起	yī qǐ	一	in the same place; together; with
一下儿	yī xià r	一	erhua variant of 一下; one time; once; all of sudden
一些	yī xiē	一	some; a few; a little
一样	yī yàng	一	same; like; equal to
衣服	yī fu	衣	clothes
医生	yī shēng	匸	doctor
医院	yī yuàn	匸	hospital
用	yòng	用	to use; to employ; to have to
有	yǒu	月	to have; there is; (bound form) having; with; -ful; -ed; -al (as in 意 intentional)
有的	yǒu de	月	(there are) some (who are...); some (exist)
有名	yǒu míng	月	famous; well-known
有时	yǒu shí	月	sometimes; now and then
有时候	yǒu shí hou	月	sometimes
有些	yǒu xiē	月	some; somewhat
有一些	yǒu yī xiē	月	somewhat; rather; some
有用	yǒu yòng	月	useful
右	yòu	口	(bound form) right; right-hand side; (bound form) (politics) right of center; (bound form) (old) west
右边	yòu bian	口	right side; right, to the right
雨	yǔ	雨	rain
元	yuán	儿	currency unit (esp. Chinese yuan); first; original
远	yuǎn	辶	far; distant; remote
月	yuè	月	moon; month; monthly
再	zài	冂	again; once more; re-; second; another; then (after sth, and not until then)
再见	zài jiàn	冂	goodbye; see you again later
在	zài	土	to exist; to be alive; (of sb or sth) to be (located) at; (used before a verb to indicate an action in progress)
在家	zài jiā	土	to be at home; (at a workplace) to be in (as opposed to being away on official business 差); (Buddhism etc) to remain a layman (as opposed to becoming a monk or a nun 家)
早	zǎo	日	early; morning; Good morning!
早饭	zǎo fàn	日	breakfast
早上	zǎo shang	日	early morning
怎么	zěn me	心	how?; what?; why?
站	zhàn	立	station; to stand; to halt
找	zhǎo	扌	to try to find; to look for; to call on sb
找到	zhǎo dào	扌	to find
这	zhè	辶	(pronoun) this; these; (bound form) this; the (followed by a noun); (bound form) this; these (followed by a classifier) (in this sense, commonly pr. [zhèi], esp. in Beijing)
这边	zhè biān	辶	this side; here
这儿	zhè r	辶	here
这里	zhè lǐ	辶	variant of 这里
这些	zhè xiē	辶	these
着	zhāo	目	(chess) move; trick; all right!
真	zhēn	目	really; truly; indeed
真的	zhēn de	目	really, truly, indeed
正	zhēng	止	first month of the lunar year
正在	zhèng zài	止	just at (that time); right in (that place); right in the middle of (doing sth)
知道	zhī dào	矢	to know; to become aware of; also pr. [zhī dao]
知识	zhī shi	矢	knowledge; intellectual
中	zhōng	丨	within; among; in; middle; center; while (doing sth); during
中国	Zhōng guó	丨	China
中间	zhōng jiān	丨	the middle; the inside; in the middle; within; between; among; during; in the meantime
中文	Zhōng wén	丨	Chinese language
中午	zhōng wǔ	丨	noon; midday
中学	zhōng xué	丨	middle school
中学生	zhōng xué shēng	丨	middle-school student; high school student
重	chóng	里	to repeat; repetition; again
重要	zhòng yào	里	important; significant; major
住	zhù	亻	to live; to dwell; to stay
准备	zhǔn bèi	冫	preparation; to prepare; to intend
桌子	zhuō zi	木	table; desk
字	zì	子	letter; symbol; character
子	zǐ	子	son; child; seed
走	zǒu	走	to walk; to go; to run
走路	zǒu lù	走	to walk; to go on foot
最	zuì	曰	variant of 最
最好	zuì hǎo	曰	best; (you) had better (do what we suggest)
最后	zuì hòu	曰	final; last; finally
昨天	zuó tiān	日	yesterday
左	zuǒ	工	left; the Left (politics); east
左边	zuǒ bian	工	left; the left side; to the left of
坐	zuò	土	to sit; to take a seat; to take (a bus, airplane etc)
坐下	zuò xia	土	to sit down
做	zuò	亻	to make; to produce; to write; to compose; to do; to engage in; to hold (a party etc)
''';

const hsk2Str = '''
啊	ā	口	interjection of surprise; Ah!; Oh!
爱情	ài qíng	爫	romance; love (romantic)
爱人	ài ren	爫	spouse (PRC); lover (non-PRC)
安静	ān jìng	宀	quiet; peaceful; calm
安全	ān quán	宀	safe; secure; safety; security
白色	bái sè	白	white; fig. reactionary; anti-communist
班长	bān zhǎng	王	class monitor; squad leader; team leader
办	bàn	力	to do; to manage; to handle
办法	bàn fǎ	力	means; method; way (of doing sth)
办公室	bàn gōng shì	力	office; business premises; bureau
半夜	bàn yè	十	midnight; in the middle of the night
帮助	bāng zhù	巾	assistance; aid; to help; to assist
饱	bǎo	饣	to eat till full; satisfied
报名	bào míng	扌	to sign up; to enter one's name; to apply
报纸	bào zhǐ	扌	newspaper; newsprint
北方	běi fāng	匕	north; the northern part a country; China north of the Yellow River
背	bēi	⺼	variant of 背
比如	bǐ rú	比	for example; for instance; such as
比如说	bǐ rú shuō	比	for example
笔	bǐ	⺮	pen; pencil; writing brush
笔记	bǐ jì	⺮	to take down (in writing); notes; a type of literature consisting mainly of short sketches
笔记本	bǐ jì běn	⺮	notebook (stationery); notebook (computing)
必须	bì xū	心	to have to; must; compulsory
边	biān	辶	side; edge; margin
变	biàn	又	to change; to become different; to transform
变成	biàn chéng	又	to change into; to turn into; to become
便宜	biàn yí	亻	convenient
遍	biàn	辶	variant of 遍
表	biǎo	衣	exterior surface; family relationship via females; to show (one's opinion)
不错	bù cuò	一	correct; right; not bad
不但	bù dàn	一	not only (... but also ...)
不够	bù gòu	一	not enough; insufficient; inadequate
不过	bù guò	一	only; merely; no more than
不好意思	bù hǎo yì si	一	to feel embarrassed; to find it embarrassing; to be sorry (for inconveniencing sb)
不久	bù jiǔ	一	not long (after); before too long; soon
不满	bù mǎn	一	resentful; discontented; dissatisfied
不如	bù rú	一	not equal to; not as good as; inferior to
不少	bù shǎo	一	many; a lot; not few
不太	bù tài	一	Not too
不同	bù tóng	一	different; distinct; not the same
不行	bù xíng	一	won't do; be out of the question; be no good
不要	bù yào	一	don't!; must not
不一定	bù yī dìng	一	not necessarily; maybe
不一会儿	bù yīhuǐr5	一	Take a short while
部分	bù fen	阝	part; share; section
才	cái	扌	ability; talent; sb of a certain type; a capable individual
菜单	cài dān	艹	menu
参观	cān guān	厶	to look around; to tour; to visit
参加	cān jiā	厶	to participate; to take part; to join
草	cǎo	艹	variant of 草
草地	cǎo dì	艹	lawn; meadow; sod
层	céng	尸	to pile on top of one another; layer; stratum; floor (of a building); story
查	chá	木	to research; to check; to investigate
差不多	chà bu duō	工	almost; nearly; more or less
常见	cháng jiàn	巾	commonly seen; common; to see sth frequently
常用	cháng yòng	巾	in common usage
场	cháng	土	threshing floor; classifier for events and happenings: spell, episode, bout
超过	chāo guò	走	to surpass; to exceed; to outstrip
超市	chāo shì	走	supermarket (abbr. for 超级市场)
车辆	chē liàng	车	vehicle
称	chèn	禾	to fit; balanced; suitable
成	chéng	戈	to succeed; to finish; to complete
成绩	chéng jì	戈	achievement; performance records; grades
成为	chéng wéi	戈	to become; to turn into
出发	chū fā	凵	to set off; to start (on a journey)
出国	chū guó	凵	to go abroad; to leave the country
出口	chū kǒu	凵	an exit; to speak; to export
出门	chū mén	凵	to go out; to leave home; to go on a journey
出生	chū shēng	凵	to be born
出现	chū xiàn	凵	to appear; to arise; to emerge
出院	chū yuàn	凵	to leave hospital; to be discharged from hospital
出租	chū zū	凵	to rent
出租车	chū zū chē	凵	taxi; (Tw) rental car
船	chuán	舟	variant of 船
吹	chuī	口	to blow; to play a wind instrument; to blast
春节	Chūn jié	日	Spring Festival (Chinese New Year)
春天	chūn tiān	日	spring (season)
词	cí	讠	old variant of 词
词典	cí diǎn	讠	dictionary; also written 辞典
词语	cí yǔ	讠	word (general term including monosyllables through to short phrases); term (e.g. technical term); expression
从小	cóng xiǎo	人	from childhood; from a young age
答应	dā ying	⺮	to answer; to respond; to answer positively; to agree; to accept; to promise
打工	dǎ gōng	扌	to work a temporary or casual job; (of students) to have a job outside of class time, or during vacation
打算	dǎ suàn	扌	to plan; to intend; to calculate
打印	dǎ yìn	扌	to affix a seal; to stamp; to print out (with a printer)
大部分	dà bù fen	大	in large part; the greater part; the majority
大大	dà dà	大	greatly; enormously; (dialect) dad
大多数	dà duō shù	大	(great) majority
大海	dà hǎi	大	sea; ocean
大家	dà jiā	大	everyone; influential family; great expert
大量	dà liàng	大	great amount; large quantity; bulk
大门	dà mén	大	entrance; door; gate
大人	dà ren	大	adult; grownup; title of respect toward superiors
大声	dà shēng	大	loud voice; in a loud voice; loudly
大小	dà xiǎo	大	dimension; magnitude; size
大衣	dà yī	大	overcoat; topcoat; cloak
大自然	dà zì rán	大	nature (the natural world)
带	dài	巾	band; belt; girdle
带来	dài lái	巾	to bring; (fig.) to bring about; to produce
单位	dān wèi	丷	unit (of measure); unit (group of people as a whole); work unit (place of employment, esp. in the PRC prior to economic reform)
但	dàn	亻	but; yet; however; still; merely; only; just
但是	dàn shì	亻	but; however
蛋	dàn	虫	egg; oval-shaped thing
当	dāng	⺌	(onom.) dong; ding dong (bell)
当时	dāng shí	⺌	then; at that time; while
到处	dào chù	刂	everywhere
倒	dǎo	亻	to fall; to collapse; to lie horizontally; to fail; to go bankrupt; to overthrow
道	dào	辶	road; path; principle
道理	dào li	辶	reason; argument; sense
道路	dào lù	辶	road; path; way
地球	dì qiú	土	the earth
地铁	dì tiě	土	underground railway; subway; subway train
地铁站	dì tiě zhàn	土	subway station
的话	de huà	白	if (coming after a conditional clause)
得	dé	彳	to obtain; to get; to gain
得出	dé chū	彳	to obtain (a result); to arrive at (a conclusion)
灯	dēng	火	lamp; light; lantern
等到	děng dào	⺮	to wait until; by the time when (sth is ready etc)
等于	děng yú	⺮	to equal; to be tantamount to
低	dī	亻	low; beneath; to lower (one's head)
点头	diǎn tóu	灬	to nod
店	diàn	广	inn; old-style hotel; (bound form) shop; store
掉	diào	扌	to fall; to drop; to lag behind
东北	dōng běi	一	northeast
东方	dōng fāng	一	east
东南	dōng nán	一	southeast
冬天	dōng tiān	⺀	winter
懂	dǒng	忄	to understand; to comprehend
懂得	dǒng de	忄	to understand; to know; to comprehend
动物	dòng wù	力	animal
动物园	dòng wù yuán	力	zoo
读音	dú yīn	讠	pronunciation; literary (rather than colloquial) pronunciation of a Chinese character
度	dù	广	to pass; to spend (time); measure
短	duǎn	矢	short; brief; to lack
短信	duǎn xìn	矢	text message; SMS
段	duàn	殳	paragraph; section; segment
队	duì	阝	squadron; team; group
队长	duì zhǎng	阝	captain; team leader
对话	duì huà	寸	to talk (with sb); dialogue; conversation
对面	duì miàn	寸	(sitting) opposite; across (the street); directly in front
多久	duō jiǔ	夕	(of time) how long?; (not) a long time
多么	duō me	夕	how (wonderful etc); what (a great idea etc); however (difficult it may be etc)
多数	duō shù	夕	majority; most
多云	duō yún	夕	cloudy (meteorology)
而且	ér qiě	而	(not only ...) but also; moreover; in addition
发	fā	又	to send out; to show (one's feeling); to issue
发现	fā xiàn	又	to notice; to become aware of; to discover; to find; to detect; a discovery
饭馆	fàn guǎn	饣	restaurant
方便	fāng biàn	方	convenient; suitable; to facilitate
方便面	fāng biàn miàn	方	instant noodles
方法	fāng fǎ	方	method; way; means
方面	fāng miàn	方	respect; aspect; field
方向	fāng xiàng	方	direction; orientation
放下	fàng xià	攵	to lay down; to put down; to let go of
放心	fàng xīn	攵	to feel relieved; to feel reassured; to be at ease
分开	fēn kāi	刀	to separate; to part
分数	fēn shù	刀	(exam) grade; mark; score
分钟	fēn zhōng	刀	minute
份	fèn	亻	classifier for gifts, newspaper, magazine, papers, reports, contracts etc; variant of 分
封	fēng	寸	to confer; to grant; to bestow a title
服务	fú wù	月	to serve; service
复习	fù xí	夊	to review; revision
该	gāi	讠	should; ought to; probably
改	gǎi	攵	to change; to alter; to transform
改变	gǎi biàn	攵	to change; to alter; to transform
感到	gǎn dào	心	to feel; to sense; to perceive
感动	gǎn dòng	心	to move (sb); to touch (sb emotionally); moving
感觉	gǎn jué	心	feeling; impression; sensation; to feel; to perceive
感谢	gǎn xiè	心	(express) thanks; gratitude; grateful
干杯	gān bēi	十	to drink a toast; Cheers! (proposing a toast); Here's to you!
干活儿	gàn huó r	十	erhua variant of 干活; (coll.) to work; (coll.) to be employed
刚	gāng	刂	hard; firm; strong
刚才	gāng cái	刂	just now; a moment ago
刚刚	gāng gang	刂	just recently; just a moment ago
高级	gāo jí	高	high level; high grade; advanced
高中	gāo zhōng	高	senior high school; abbr. for 高级中学
个子	gè zi	丨	height; stature; build
更	gēng	曰	to change or replace; to experience; one of the five two-hour periods into which the night was formerly divided
公共汽车	gōng gòng qì chē	八	bus
公交车	gōng jiāo chē	八	public transport vehicle; town bus
公斤	gōng jīn	八	kilogram (kg)
公里	gōng lǐ	八	kilometer
公路	gōng lù	八	highway; road
公平	gōng píng	八	fair; impartial
公司	gōng sī	八	company; firm; corporation
公园	gōng yuán	八	park (for public recreation)
狗	gǒu	犭	dog
够	gòu	夕	enough (sufficient); enough (too much); (coll.) (before adj.) really
故事	gù shì	攵	old practice
故意	gù yì	攵	deliberately; on purpose
顾客	gù kè	页	customer; client
关机	guān jī	丷	to turn off (a machine or device); to finish shooting a film
关心	guān xīn	丷	to be concerned about; to care about
观点	guān diǎn	见	point of view; viewpoint; standpoint
广场	guǎng chǎng	广	public square; plaza
广告	guǎng gào	广	to advertise; a commercial; advertisement
国际	guó jì	囗	international
过来	guò lái	辶	to come over; to manage; to handle
过年	guò nián	辶	to celebrate the Chinese New Year
过去	guò qù	辶	(in the) past; former; previous
海	hǎi	氵	ocean; sea; great number of people or things
海边	hǎi biān	氵	coast; seaside; seashore
喊	hǎn	口	to yell; to shout; to call out for (a person)
好处	hǎo chǔ	女	easy to get along with
好多	hǎo duō	女	many; quite a lot; much better
好久	hǎo jiǔ	女	quite a while
好人	hǎo rén	女	good person; healthy person; person who tries not to offend anyone, even at the expense of principle
好事	hǎo shì	女	good action, deed, thing or work (also sarcastic, "a fine thing indeed"); charity; happy occasion
好像	hǎo xiàng	女	as if; to seem like
合适	hé shì	口	suitable; fitting; appropriate
河	hé	氵	river
黑	hēi	黑	black; dark; sinister
黑板	hēi bǎn	黑	blackboard
黑色	hēi sè	黑	black
红	hóng	纟	red; popular; revolutionary
红色	hóng sè	纟	red (color); revolutionary
后来	hòu lái	口	afterwards; later; newly arrived
忽然	hū rán	心	suddenly; all of a sudden
湖	hú	氵	lake
护照	hù zhào	扌	passport
花园	huā yuán	艹	garden
画	huà	田	to draw; to paint; picture; painting; to draw (a line) (variant of 划)
画儿	huà r	田	picture; drawing; painting
画家	huà jiā	田	painter
坏处	huài chu	土	harm; troubles
坏人	huài rén	土	bad person; villain
换	huàn	扌	to exchange; to change (clothes etc); to substitute
欢迎	huān yíng	欠	to welcome; welcome
黄	huáng	黄	yellow; pornographic; to fall through
黄色	huáng sè	黄	yellow (color); pornographic
回国	huí guó	囗	to return to one's home country
活动	huó dòng	氵	to exercise; to move about; to operate
或	huò	戈	maybe; perhaps; might
或者	huò zhě	戈	or; possibly; maybe; perhaps
机会	jī huì	木	opportunity; chance; occasion
鸡	jī	鸟	fowl; chicken; (slang) prostitute
级	jí	纟	level; grade; rank
急	jí	心	urgent; pressing; rapid
计划	jì huà	讠	plan; project; program
计算机	jì suàn jī	讠	computer; (Tw) calculator
加	jiā	力	to add; plus; (used after an adverb such as 不, 大, 稍 etc, and before a disyllabic verb, to indicate that the action of the verb is applied to sth or sb previously mentioned)
加油	jiā yóu	力	to add oil; to top up with gas; to refuel
家庭	jiā tíng	宀	family; household
家长	jiā zhǎng	宀	head of a household; family head; patriarch
假	gēi	亻	used in 掰
假期	jià qī	亻	vacation
检查	jiǎn chá	木	inspection; to examine; to inspect
见到	jiàn dào	见	to see
见过	jiànguò	见	seen
件	jiàn	亻	item; component; classifier for events, things, clothes etc
健康	jiàn kāng	亻	health; healthy
讲	jiǎng	讠	to speak; to explain; to negotiate
讲话	jiǎng huà	讠	a speech; to speak; to talk
交	jiāo	亠	to hand over; to deliver; to pay (money)
交给	jiāo gěi	亠	to give; to deliver; to hand over
交朋友	jiāo péng you	亠	to make friends; (dialect) to start an affair with sb
交通	jiāo tōng	亠	to be connected; traffic; transportation
角	jiǎo	角	angle; corner; horn
角度	jiǎo dù	角	angle; point of view
饺子	jiǎo zi	饣	dumpling; pot-sticker
脚	jiǎo	⺼	foot; leg (of an animal or an object); base (of an object)
叫作	jiào zuò	口	to call; to be called
教师	jiào shī	攵	teacher
教室	jiào shì	攵	classroom
教学	jiāo xué	攵	to teach (as a professor)
教育	jiào yù	攵	to educate; to teach; education
接	jiē	扌	to receive; to answer (the phone); to meet or welcome sb
接到	jiē dào	扌	to receive (letter etc)
接受	jiē shòu	扌	to accept; to receive
接下来	jiē xià lái	扌	to accept; to take; next
接着	jiē zhe	扌	to catch and hold on; to continue; to go on to do sth
街	jiē	行	street
节	jiē	艹	see 节骨眼
节目	jié mù	艹	program; item (on a program)
节日	jié rì	艹	holiday; festival
结果	jiē guǒ	纟	to bear fruit
借	jiè	亻	to lend; to borrow; by means of
今后	jīn hòu	人	hereafter; henceforth; in the future
斤	jīn	斤	catty; (PRC) weight equal to 500 g; (Tw) weight equal to 600 g
近	jìn	辶	near; close to; approximately
进入	jìn rù	辶	to enter; to join; to go into
进行	jìn xíng	辶	to advance; to conduct; underway
经常	jīng cháng	纟	frequently; constantly; regularly; often; day-to-day; everyday; daily
经过	jīng guò	纟	to pass; to go through; process
经理	jīng lǐ	纟	manager; director
酒	jiǔ	酉	wine (esp. rice wine); liquor; spirits
酒店	jiǔ diàn	酉	wine shop; pub (public house); hotel
就要	jiù yào	尢	will; shall; to be going to
举	jǔ	丶	variant of 举
举手	jǔ shǒu	丶	to raise a hand; to put up one's hand (as signal)
举行	jǔ xíng	丶	to hold (a meeting, ceremony etc)
句	gōu	口	variant of 勾
句子	jù zi	口	sentence
卡	kǎ	卜	to stop; to block; (computing) (coll.) slow
开机	kāi jī	廾	to start an engine; to boot up (a computer); to press Ctrl-Alt-Delete
开心	kāi xīn	廾	to feel happy; to rejoice; to have a great time
开学	kāi xué	廾	foundation of a University or College; school opening; the start of a new term
看法	kàn fǎ	目	way of looking at a thing; view; opinion
考生	kǎo shēng	耂	exam candidate; student whose name has been put forward for an exam
靠	kào	非	to lean against or on; to stand by the side of; to come near to
科	kē	禾	branch of study; administrative section; division
科学	kē xué	禾	science; scientific knowledge; scientific
科学家	kē xué jiā	禾	scientist
可爱	kě ài	口	adorable; cute; lovely
可能	kě néng	口	might (happen); possible; probable
可怕	kě pà	口	awful; dreadful; fearful
可是	kě shì	口	but; however; (used for emphasis) indeed
可以	kě yǐ	口	can; may; possible
克	kè	儿	to be able to; to subdue; to restrain
刻	kè	刂	quarter (hour); moment; to carve
客人	kè rén	宀	visitor; guest; customer
课堂	kè táng	讠	classroom
空气	kōng qì	穴	air; atmosphere
哭	kū	口	to cry; to weep
快餐	kuài cān	忄	fast food; snack; quick meal
快点儿	kuài diǎn r	忄	erhua variant of 快点; to do smh more quickly; Hurry up!
快乐	kuài lè	忄	happy; joyful
快要	kuài yào	忄	nearly at the point of (doing sth); about to (do sth)
筷子	kuài zi	⺮	chopsticks
拉	lā	扌	to pull; to play (a bowed instrument); to drag
来自	lái zì	木	to come from (a place); From: (in email header)
蓝	lán	艹	blue; indigo plant
蓝色	lán sè	艹	blue (color)
篮球	lán qiú	⺮	basketball
老年	lǎo nián	老	elderly; old age; autumn of one's years
老朋友	lǎo péng you	老	old friend; (slang) period; menstruation
老是	lǎo shi	老	always
离	chī	禸	mythical beast (archaic)
离开	lí kāi	禸	to depart; to leave
礼物	lǐ wù	礻	gift; present
里头	lǐ tou	里	inside; interior
理想	lǐ xiǎng	王	an ideal; a dream; ideal
例如	lì rú	亻	for example; for instance; such as
例子	lì zi	亻	case; (for) instance; example
脸	liǎn	⺼	face
练	liàn	纟	to practice; to train; to drill
练习	liàn xí	纟	to practice; exercise; drill
凉	liáng	冫	cool; cold
凉快	liáng kuai	冫	nice and cold; pleasantly cool
亮	liàng	亠	bright; clear; resonant
辆	liàng	车	classifier for vehicles
零下	líng xià	雨	below zero
流	liú	氵	to flow; to disseminate; to circulate or spread
流利	liú lì	氵	fluent
流行	liú xíng	氵	(of a contagious disease etc) to spread; to propagate; (of a style of clothing, song etc) popular
留	liú	田	old variant of 留
留下	liú xià	田	to leave behind; to stay behind; to remain
留学生	liú xué shēng	田	student studying abroad; (foreign) exchange student
路边	lù biān	足	curb; roadside; wayside
旅客	lǚ kè	方	traveler; tourist
旅行	lǚ xíng	方	to travel; journey; trip
旅游	lǚ yóu	方	trip; journey; tourism
绿	lǜ	纟	green; (slang) (derived from 绿帽子) to cheat on (one's spouse or boyfriend or girlfriend)
绿色	lǜ sè	纟	green
卖	mài	十	to sell; to betray; to spare no effort
满	mǎn	氵	to fill; full; filled
满意	mǎn yì	氵	satisfied; pleased; to one's satisfaction
猫	māo	犭	cat; (dialect) to hide oneself; (coll.) modem
米	mǐ	米	rice; meter (classifier)
面	miàn	面	face; side; surface
面前	miàn qián	面	in front of; facing; (in the) presence (of)
名	míng	口	name; noun (part of speech); place (e.g. among winners)
名称	míng chēng	口	name (of a thing); name (of an organization)
名单	míng dān	口	list of names
明星	míng xīng	日	star; celebrity
目的	mù dì	目	purpose; aim; goal; target; objective
拿出	ná chū	手	to take out; to put out; to provide
拿到	ná dào	手	to get; to obtain
那会儿	nà huì r	阝	at that time (in the past or the future); also pr. [nèi huì r]
那么	nà me	阝	like that; in that way; or so
那时	nà shí	阝	then; at that time; in those days
那时候	nà shí hou	阝	at that time
那样	nà yàng	阝	that kind; that sort
南方	nán fāng	十	south; the southern part of the country; the South
难过	nán guò	又	to feel sad; to feel unwell; (of life) to be difficult
难看	nán kàn	又	ugly; unsightly
难受	nán shòu	又	to feel unwell; to suffer pain; to be difficult to bear
难题	nán tí	又	difficult problem
难听	nán tīng	又	unpleasant to hear; coarse; vulgar
能够	néng gòu	⺼	to be capable of; to be able to; can
年级	nián jí	干	grade; year (in school, college etc)
年轻	nián qīng	干	young
鸟	diǎo	鸟	variant of 屌; penis
弄	lòng	廾	lane; alley
努力	nǔ lì	力	to make an effort; to try hard; to strive; hard-working; conscientious
爬	pá	爪	to crawl; to climb; to get up or sit up
爬山	pá shān	爪	to climb a mountain; to mountaineer; hiking
怕	pà	忄	to be afraid; to fear; to dread
排	pái	扌	a row; a line; to set in order
排队	pái duì	扌	to line up
排球	pái qiú	扌	volleyball
碰	pèng	石	variant of 碰
碰到	pèng dào	石	to come across; to run into; to meet
碰见	pèng jiàn	石	to run into; to meet (unexpectedly); to bump into
篇	piān	⺮	sheet; piece of writing; bound set of bamboo slips used for record keeping (old)
片	piān	片	disk; sheet
漂亮	piào liang	氵	pretty; beautiful
平	píng	广	flat; level; equal
平安	píng ān	广	safe and sound; well; without mishap
平常	píng cháng	广	ordinary; common; usually
平等	píng děng	广	equal; equality
平时	píng shí	广	ordinarily; in normal times; in peacetime
瓶	píng	瓦	bottle; vase; pitcher
瓶子	píng zi	瓦	bottle
普通	pǔ tōng	日	common; ordinary; general
普通话	pǔ tōng huà	日	Mandarin (common language); Putonghua (common speech of the Chinese language); ordinary speech
其他	qí tā	八	other; (sth or sb) else; the rest
其中	qí zhōng	八	among; in; included among these
骑	jì	马	(Tw) saddle horse; mounted soldier
骑车	qí chē	马	to ride a bike (motorbike or bicycle)
起飞	qǐ fēi	走	(of an aircraft) to take off
气	qì	气	gas; air; smell; weather
气温	qì wēn	气	air temperature
千	qiān	十	thousand
千克	qiān kè	十	kilogram
前年	qián nián	刂	the year before last
墙	qiáng	土	variant of 墙, wall
青年	qīng nián	青	youth; youthful years; young person
青少年	qīng shào nián	青	adolescent; youth; teenager
轻	qīng	车	light; easy; gentle
清楚	qīng chu	氵	clear; distinct; to understand thoroughly
晴	qíng	日	clear; fine (weather)
晴天	qíng tiān	日	clear sky; sunny day
请客	qǐng kè	讠	to give a dinner party; to entertain guests; to invite to dinner
请求	qǐng qiú	讠	to request; to ask; request
秋天	qiū tiān	禾	autumn
求	qiú	氺	to seek; to look for; to request
球场	qiú chǎng	王	stadium; sports ground; court
球队	qiú duì	王	sports team (basketball, soccer, football etc)
球鞋	qiú xié	王	athletic shoes
取	qǔ	又	to take; to get; to choose
取得	qǔ dé	又	to acquire; to get; to obtain
全	quán	入	all; whole; entire
全部	quán bù	入	whole; all
全国	quán guó	入	whole nation; nationwide; countrywide
全家	quán jiā	入	whole family
全年	quán nián	入	the whole year; all year long
全身	quán shēn	入	the whole body; (typography) em
全体	quán tǐ	入	all; entire
然后	rán hòu	灬	then; after that; afterwards
让	ràng	讠	to yield; to permit; to let sb do sth
热情	rè qíng	灬	cordial; enthusiastic; passion
人口	rén kǒu	人	population; people
人们	rén men	人	people
人数	rén shù	人	number of people
认为	rèn wéi	讠	to believe; to think; to consider; to feel
日报	rì bào	日	daily newspaper
日子	rì zi	日	day; a (calendar) date; days of one's life
如果	rú guǒ	女	if; in case; in the event that
入口	rù kǒu	入	entrance; to import
商量	shāng liang	口	to consult; to talk over; to discuss
商人	shāng rén	口	merchant; businessman
上周	shàng zhōu	一	last week
少年	shào nián	小	early youth; youngster; (literary) youth
少数	shǎo shù	小	small number; few; minority
身边	shēn biān	身	at one's side; on hand
什么样	shén me yàng	亻	what kind?; what sort?
生	shēng	生	to be born; to give birth; life
生词	shēng cí	生	new word (in textbook); word that is unfamiliar or not yet studied
生活	shēng huó	生	to live; life; livelihood
声音	shēng yīn	士	voice; sound
省	shěng	目	to save; to economize; to be frugal; to omit; to delete; to leave out; province
十分	shí fēn	十	very; completely; utterly
实际	shí jì	宀	reality; practice; practical
实习	shí xí	宀	to practice; field work; to intern
实现	shí xiàn	宀	to achieve; to implement; to realize
实在	shí zài	宀	really; actually; indeed
食物	shí wù	食	food
使用	shǐ yòng	亻	to use; to employ; to apply
市	shì	巾	market; city
市长	shì zhǎng	巾	mayor
事情	shì qing	亅	affair; matter; thing; business
收	shōu	攵	to receive; to accept; to collect
收到	shōu dào	攵	to receive
收入	shōu rù	攵	to take in; income; revenue
手表	shǒu biǎo	手	wristwatch
受到	shòu dào	又	to receive (praise, an education, punishment etc); to be ...ed (praised, educated, punished etc)
舒服	shū fu	舌	comfortable; feeling well
熟	shú	灬	ripe; mature; thoroughly cooked; done; familiar; acquainted
数	shǔ	攵	to count; to count as; to regard as; to enumerate; to list
数字	shù zì	攵	numeral; digit; number
水平	shuǐ píng	水	level (of achievement etc); standard; horizontal
顺利	shùn lì	页	smoothly; without a hitch
说明	shuō míng	讠	to explain; to illustrate; to indicate
司机	sī jī	口	chauffeur; driver
送到	sòng dào	辶	Deliver
送给	sòng gěi	辶	to send; to give as a present
算	suàn	⺮	to regard as; to figure; to calculate
虽然	suī rán	虫	although; even though (often used correlatively with 是 or 是 etc)
随便	suí biàn	阝	as one wishes; as one pleases; at random
随时	suí shí	阝	at any time; at all times; at the right time; whenever necessary
所以	suǒ yǐ	户	therefore; as a result; so
所有	suǒ yǒu	户	all; to have; to possess; to own
它	tā	宀	it
它们	tā men	宀	they (for inanimate objects)
太太	tài tai	大	married woman; Mrs.; Madam
太阳	tài yang	大	sun; abbr. for 太阳穴
态度	tài du	心	manner; bearing; attitude
讨论	tǎo lùn	讠	to discuss; to talk over
套	tào	大	to cover; to encase; cover
特别	tè bié	牛	unusual; special; very; especially; particularly; expressly; for a specific purpose
特点	tè diǎn	牛	characteristic (feature); trait; feature
疼	téng	疒	(it) hurts; sore; to love dearly
提	dī	扌	used in 防 and 溜
提出	tí chū	扌	to raise (an issue); to propose; to put forward
提到	tí dào	扌	to mention; to raise (a subject); to refer to
提高	tí gāo	扌	to raise; to increase; to improve
题	tí	页	topic; problem for discussion; exam question
体育	tǐ yù	亻	sports; physical education
体育场	tǐ yù chǎng	亻	stadium
体育馆	tǐ yù guǎn	亻	gym; gymnasium; stadium
天上	tiān shàng	大	celestial; heavenly
条	tiáo	木	strip; item; article
条件	tiáo jiàn	木	condition; circumstance; term; factor; requirement; prerequisite; qualification; situation; state; condition
听讲	tīng jiǎng	口	to attend a lecture; to listen to a talk
听说	tīng shuō	口	to hear (sth said); one hears (that); hearsay
停	tíng	亻	to stop; to halt; to park (a car)
停车	tíng chē	亻	to pull up (stop one's vehicle); to park; (of a machine) to stop working
停车场	tíng chē chǎng	亻	parking lot; car park
挺	tǐng	扌	straight; erect; to stick out (a part of the body)
挺好	tǐng hǎo	扌	very good
通	tōng	辶	to go through; to know well; (suffix) expert
通过	tōng guò	辶	to pass through; to get through; to adopt (a resolution); to pass (legislation); to pass (a test)
通知	tōng zhī	辶	to notify; to inform; notice
同时	tóng shí	口	at the same time; simultaneously
同事	tóng shì	口	colleague; co-worker
同样	tóng yàng	口	same; equal; equivalent
头	tóu	大	head; hair style; the top
头发	tóu fa	大	hair (on the head)
图片	tú piàn	囗	picture; photograph
推	tuī	扌	to push; to cut; to refuse
腿	tuǐ	⺼	leg
外地	wài dì	夕	parts of the country other than where one is
外卖	wài mài	夕	(of a restaurant) to provide a takeout or home delivery meal; takeout (business); takeout (meal)
完	wán	宀	to finish; to be over; whole
完成	wán chéng	宀	to complete; to accomplish
完全	wán quán	宀	complete; whole; totally; entirely
晚安	wǎn ān	日	Good night!; Good evening!
晚报	wǎn bào	日	evening newspaper; (in a newspaper's name) Evening News
晚餐	wǎn cān	日	evening meal; dinner
晚会	wǎn huì	日	evening party
碗	wǎn	石	variant of 碗
万	mò	一	used in 俟
网	wǎng	网	net; network
网球	wǎng qiú	网	tennis; tennis ball
网站	wǎng zhàn	网	website; network station; node
往	wǎng	彳	to go (in a direction); to; towards
为	wéi	丶	as (in the capacity of); to take sth as; to act as
为什么	wèi shén me	丶	why?; for what reason?
位	wèi	亻	position; location; place
味道	wèi dao	口	flavor; taste; (fig.) feeling (of ...); sense (of ...); hint (of ...); (fig.) interest; delight
喂	wéi	口	hello (when answering the phone)
温度	wēn dù	氵	temperature
闻	wén	门	to hear; news; well-known
问路	wèn lù	门	to ask for directions; to ask the way (to some place)
问题	wèn tí	门	question; problem; issue
午餐	wǔ cān	十	lunch; luncheon
午睡	wǔ shuì	十	to take a nap; siesta
习惯	xí guàn	冫	habit; custom; usual practice
洗衣机	xǐ yī jī	氵	washing machine; washer
洗澡	xǐ zǎo	氵	to bathe; to take a shower
西北	xī běi	西	northwest
西餐	xī cān	西	Western-style food
西方	Xī fāng	西	the West; the Occident; Western countries
西南	xī nán	西	southwest
西医	xī yī	西	Western medicine; a doctor trained in Western medicine
下雪	xià xuě	一	to snow
下周	xià zhōu	一	next week
夏天	xià tiān	夊	summer
相机	xiàng jī	目	camera (abbr. for 照相机); at the opportune moment; as the circumstances allow
相同	xiāng tóng	目	identical; same
相信	xiāng xìn	目	to be convinced (that sth is true); to believe; to accept sth as true
响	xiǎng	口	echo; sound; noise
想到	xiǎng dào	心	to think of; to call to mind; to anticipate
想法	xiǎng fǎ	心	way of thinking; opinion; notion; to think of a way (to do sth)
想起	xiǎng qǐ	心	to recall; to think of; to call to mind
向	xiàng	口	towards; to face; to turn towards
像	xiàng	亻	to resemble; to be like; to look as if
小声	xiǎo shēng	小	in a low voice; (speak) in whispers
小时候	xiǎo shí hou	小	in one's childhood
小说	xiǎo shuō	小	novel; fiction
小心	xiǎo xīn	小	to be careful; to take care
小组	xiǎo zǔ	小	group
校园	xiào yuán	木	campus
校长	xiào zhǎng	木	(college, university) president; headmaster
笑话	xiào hua	⺮	joke; jest; to laugh at; to mock
笑话儿	xiàohuar5	⺮	Joke
鞋	xié	革	shoe
心里	xīn li	心	chest; heart; mind
心情	xīn qíng	心	mood; frame of mind
心中	xīn zhōng	心	central point; in one's thoughts; in one's heart
新闻	xīn wén	斤	news
信	xìn	亻	letter; mail; to trust
信号	xìn hào	亻	signal
信息	xìn xī	亻	information; news; message
信心	xìn xīn	亻	confidence; faith (in sb or sth)
信用卡	xìn yòng kǎ	亻	credit card
星星	xīng xing	日	(coll.) a star; the stars in the sky
行动	xíng dòng	行	operation; action; to move about
行人	xíng rén	行	pedestrian; traveler on foot; passer-by
行为	xíng wéi	行	action; conduct; behavior
姓	xìng	女	family name; surname; to be surnamed
姓名	xìng míng	女	surname and given name; full name
休假	xiū jià	亻	to go on vacation; to have a holiday; to take leave
许多	xǔ duō	讠	many; a lot of; much
选	xuǎn	辶	to choose; to pick; to select
学期	xué qī	子	term; semester
雪	xuě	雨	snow; (literary) to wipe away (a humiliation etc)
颜色	yán sè	页	color; countenance; appearance
眼	yǎn	目	eye; small hole; crux (of a matter)
眼睛	yǎn jing	目	eye
养	yǎng	丷	to raise (animals); to bring up (children); to keep (pets)
样子	yàng zi	木	appearance; manner; pattern
药	yào	艹	leaf of the iris; variant of 药
药店	yào diàn	艹	pharmacy
药片	yào piàn	艹	a (medicine) pill or tablet
药水	yào shuǐ	艹	medicine in liquid form; bottled medicine; lotion
要求	yāo qiú	覀	to request; to require; requirement
也许	yě xǔ	乚	perhaps; maybe
夜	yè	夕	variant of 夜
夜里	yè li	夕	during the night; at night; nighttime
一般	yī bān	一	same; ordinary; so-so
一部分	yī bù fen	一	portion; part of; subset
一点点	yī diǎn diǎn	一	a little bit
一定	yī dìng	一	surely; certainly; necessarily
一共	yī gòng	一	altogether
一路平安	yī lù píng ān	一	to have a pleasant journey; Bon voyage!
一路顺风	yī lù shùn fēng	一	to have a pleasant journey (idiom)
一生	yī shēng	一	all one's life; throughout one's life
一直	yī zhí	一	straight (in a straight line); continuously; always; all the way through
已经	yǐ jīng	己	already
以后	yǐ hòu	人	after; later; afterwards
以前	yǐ qián	人	before; formerly; previous
以上	yǐ shàng	人	that level or higher; that amount or more; the above-mentioned
以外	yǐ wài	人	apart from; other than; except for
以为	yǐ wéi	人	to think (i.e. to take it to be true that ...) (Usually there is an implication that the notion is mistaken – except when expressing one's own current opinion.)
以下	yǐ xià	人	that level or lower; that amount or less; the following
椅子	yǐ zi	木	chair
亿	yì	亻	100 million
意见	yì jiàn	心	idea; opinion; suggestion
意思	yì si	心	idea; opinion; meaning
因为	yīn wèi	囗	because; owing to; on account of
阴	yīn	阝	overcast (weather); cloudy; shady
阴天	yīn tiān	阝	cloudy day; overcast sky
音节	yīn jié	音	syllable
音乐	yīn yuè	音	music
音乐会	yīn yuè huì	音	concert
银行	yín háng	钅	bank
银行卡	yín háng kǎ	钅	bank card; ATM card
应该	yīng gāi	广	ought to; should; must
英文	Yīng wén	艹	English (language)
英语	Yīng yǔ	艹	English (language)
影片	yǐng piàn	彡	a copy of a film; film; motion picture; movie
影响	yǐng xiǎng	彡	influence; effect; to influence
永远	yǒng yuǎn	水	forever; eternal
油	yóu	氵	oil; fat; grease
游客	yóu kè	氵	traveler; tourist; (online gaming) guest player
有点儿	yǒu diǎn r	月	slightly; a little; somewhat
有空儿	yǒukòngr5	月	available
有人	yǒu rén	月	someone; people; anyone
有一点儿	yǒu yī diǎn r	月	a bit; a little
有意思	yǒu yì si	月	interesting; meaningful; enjoyable
又	yòu	又	(once) again; also; both... and...
友好	yǒu hǎo	又	friendly; amicable; close friend
鱼	yú	鱼	fish
语言	yǔ yán	讠	language
原来	yuán lái	厂	original; former; originally
原因	yuán yīn	厂	cause; origin; root cause
院	yuàn	阝	courtyard; institution
院长	yuàn zhǎng	阝	the head of an institution whose name ends in 院; chair of a board; president of a university
院子	yuàn zi	阝	courtyard; garden; yard
愿意	yuàn yì	心	to wish; to want; ready
月份	yuè fèn	月	month
月亮	yuè liang	月	the moon
越	yuè	走	to exceed; to climb over; to surpass
越来越	yuè lái yuè	走	more and more
云	yún	二	(classical) to say
运动	yùn dòng	辶	to move; to exercise; sports
咱	zán	口	variant of 咱
咱们	zán men	口	we or us (including both the speaker and the person(s) spoken to); (dialect) I or me; (dialect) (in a coaxing or familiar way) you
脏	zàng	⺼	viscera; (anatomy) organ
早餐	zǎo cān	日	breakfast
早晨	zǎo chén	日	early morning; also pr. [zǎo chen]
早就	zǎo jiù	日	already at an earlier time
怎么办	zěn me bàn	心	what's to be done
怎么样	zěn me yàng	心	how?; how about?; how was it?
怎样	zěn yàng	心	how; what kind
占	zhàn	⺊	variant of 占
站住	zhàn zhù	立	to stand
长	cháng	长	length; long; forever
长大	zhǎng dà	长	to grow up
找出	zhǎo chū	扌	to find; to search out
照顾	zhào gu	灬	to take care of; to show consideration; to attend to
照片	zhào piàn	灬	photograph; picture
照相	zhào xiàng	灬	to take a photograph
这么	zhè me	辶	so much; this much; how much?
这时	zhè shí	辶	at this time; at this moment
这时候	zhè shíhòu	辶	At this moment
这样	zhè yàng	辶	this kind of; so; this way
真正	zhēn zhèng	目	genuine; real; true; really; indeed
正常	zhèng cháng	止	regular; normal; ordinary
正好	zhèng hǎo	止	just (in time); just right; just enough
正确	zhèng què	止	correct; sound; right; proper
正是	zhèng shì	止	is precisely
直接	zhí jiē	目	direct (opposite: indirect 间接); immediate; straightforward
只	zhǐ	口	only; merely; just
只能	zhǐ néng	口	can only; obliged to do sth; to have no other choice
只要	zhǐ yào	口	if only; so long as
纸	zhǐ	纟	variant of 纸
中餐	zhōng cān	丨	lunch; Chinese meal; Chinese food
中级	zhōng jí	丨	middle level (in a hierarchy)
中年	zhōng nián	丨	middle age
中小学	zhōng xiǎo xué	丨	middle and elementary school
中心	zhōng xīn	丨	center; heart; core
中医	Zhōng yī	丨	traditional Chinese medical science; a doctor trained in Chinese medicine
重点	chóng diǎn	里	to recount (e.g. results of election); to re-evaluate
重复	chóng fù	里	to repeat; to duplicate
重视	zhòng shì	里	to attach importance to sth; to value
重新	chóng xīn	里	again; once more; re-
周	zhōu	口	to make a circuit; to circle; circle
周末	zhōu mò	口	weekend
周年	zhōu nián	口	anniversary; annual
主人	zhǔ rén	丶	master; host; owner
主要	zhǔ yào	丶	main; principal; major
住房	zhù fáng	亻	housing
住院	zhù yuàn	亻	to be in hospital; to be hospitalized
装	zhuāng	衣	adornment; to adorn; dress
准确	zhǔn què	冫	accurate; exact; precise
字典	zì diǎn	子	Chinese character dictionary (containing entries for single characters, contrasted with a 词典, which has entries for words of one or more characters); (coll.) dictionary
自己	zì jǐ	自	oneself; one's own
自行车	zì xíng chē	自	bicycle; bike
自由	zì yóu	自	freedom; liberty; free; unrestricted
走过	zǒu guò	走	to walk past; to pass by
走进	zǒu jìn	走	to enter
走开	zǒu kāi	走	to leave; to walk away; to beat it
租	zū	禾	to hire; to rent; to charter
组	zǔ	纟	to form; to organize; group
组成	zǔ chéng	纟	to form; to make up; to constitute
组长	zǔ zhǎng	纟	group leader
嘴	zuǐ	口	mouth; beak; nozzle
最近	zuì jìn	曰	recently; soon; nearest
作家	zuò jiā	亻	author
作文	zuò wén	亻	to write an essay; composition (student essay)
作业	zuò yè	亻	school assignment; homework; work
作用	zuò yòng	亻	to act on; to affect; action
座	zuò	广	seat; base; stand
座位	zuò wèi	广	seat
做到	zuò dào	亻	to accomplish; to achieve
做法	zuò fǎ	亻	way of handling sth; method for making; work method
做饭	zuò fàn	亻	to prepare a meal; to cook
''';

const hsk3Str = '''
爱心	ài xīn	爫	compassion; kindness; care for others
安排	ān pái	宀	to arrange; to plan; to set up
安装	ān zhuāng	宀	to install; to erect; to fix
按	àn	扌	to press; to push; to leave aside or shelve
按照	àn zhào	扌	according to; in accordance with; in the light of
把	bǎ	扌	to hold; to grasp; to hold a baby in position to help it urinate or defecate; handlebar
把握	bǎ wò	扌	to grasp (also fig.); to seize; to hold
白菜	bái cài	白	Chinese cabbage; pak choi
班级	bān jí	王	class (group of students); grade (in school)
搬	bān	扌	to move (i.e. relocate oneself); to move (sth relatively heavy or bulky); to shift
搬家	bān jiā	扌	to move house; to relocate; to remove (sth)
板	bǎn	木	board; plank; plate
办理	bàn lǐ	力	to handle; to transact; to conduct
保	bǎo	亻	to defend; to protect; to keep; to guarantee; to ensure; civil administration unit in the baojia 甲 system (old)
保安	bǎo ān	亻	to ensure public security; to ensure safety (for workers engaged in production); public security
保持	bǎo chí	亻	to keep; to maintain; to hold
保存	bǎo cún	亻	to conserve; to preserve; to keep
保护	bǎo hù	亻	to protect; to defend; to safeguard
保留	bǎo liú	亻	to keep; to retain; to have reservations (about sth)
保险	bǎo xiǎn	亻	insurance; to insure; safe
保证	bǎo zhèng	亻	guarantee; to guarantee; to ensure
报	bào	扌	to announce; to inform; report
报到	bào dào	扌	to report for duty; to check in; to register
报道	bào dào	扌	to report (news); report
报告	bào gào	扌	to inform; to report; to make known
北部	běi bù	匕	northern part
背后	bèi hòu	⺼	behind; at the back; in the rear
被	bèi	衤	quilt; to cover (with); (literary) to suffer (a misfortune)
被子	bèi zi	衤	quilt
本来	běn lái	木	original; originally; at first
本领	běn lǐng	木	skill; ability; capability
本事	běn shì	木	source material; original story
比较	bǐ jiào	比	to compare; to contrast; comparatively
比例	bǐ lì	比	proportion; scale
比赛	bǐ sài	比	competition (sports etc); match; to compete
必然	bì rán	心	inevitable; certain; necessity
必要	bì yào	心	necessary; essential; indispensable
变化	biàn huà	又	(intransitive) to change; to vary; change; variation
变为	biàn wéi	又	to change into
标题	biāo tí	木	title; heading; headline
标准	biāo zhǔn	木	standard; norm; criterion; (adjective) standard; good; correct; conforming to a standard
表达	biǎo dá	衣	to express; to convey
表格	biǎo gé	衣	form; table
表面	biǎo miàn	衣	surface; face; outside
表明	biǎo míng	衣	to make clear; to make known; to state clearly
表现	biǎo xiàn	衣	to show; to show off; to display
表演	biǎo yǎn	衣	play; show; performance
并	bìng	干	and; furthermore; also
并且	bìng qiě	干	and; besides; moreover
播出	bō chū	扌	to broadcast; to air (a TV program etc)
播放	bō fàng	扌	to broadcast; to transmit (by radio or TV)
补	bǔ	衤	to repair; to patch; to mend
补充	bǔ chōng	衤	to replenish; to supplement; to complement
不安	bù ān	一	unpeaceful; unstable; uneasy
不必	bù bì	一	need not; does not have to; not necessarily
不得不	bù dé bù	一	have no choice or option but to; cannot but; have to
不断	bù duàn	一	unceasing; uninterrupted; continuous
不光	bù guāng	一	not the only one; not only
不仅	bù jǐn	一	not just; not limited to; (as a correlative conjunction) not only (..., but also ...)
不论	bù lùn	一	whatever; no matter what (who, how etc); regardless of
布	bù	巾	variant of 布; to announce; to spread
步	bù	止	a step; a pace; walk
部	bù	阝	ministry; department; section
部门	bù mén	阝	department; branch; section
部长	bù zhǎng	阝	head of a (government etc) department; section chief; section head
才能	cái néng	扌	talent; ability; capacity
采取	cǎi qǔ	釆	to adopt or carry out (measures, policies, course of action); to take
采用	cǎi yòng	釆	to adopt; to employ; to use
彩色	cǎi sè	彡	color; multicolored
曾经	céng jīng	曰	once; already; former
产生	chǎn shēng	亠	to arise; to come into being; to come about; to give rise to; to bring into being; to bring about; to produce; to engender; to generate
厂	hǎn	厂	"cliff" radical in Chinese characters (Kangxi radical 27), occurring in 原, 历, 压 etc
场合	chǎng hé	土	situation; occasion; context
场所	chǎng suǒ	土	location; place
超级	chāo jí	走	super-; ultra-; hyper-
朝	cháo	月	imperial or royal court; government; dynasty
吵	chǎo	口	to quarrel; to make a noise; noisy
吵架	chǎo jià	口	to quarrel; to have a row; quarrel
衬衫	chèn shān	衤	shirt; blouse
衬衣	chèn yī	衤	shirt
称为	chēng wéi	禾	to be called; to be known as; to call it "..."
成功	chéng gōng	戈	success; to succeed
成果	chéng guǒ	戈	result; achievement; gain
成就	chéng jiù	戈	accomplishment; success; achievement
成立	chéng lì	戈	to establish; to set up; to be tenable
成熟	chéng shú	戈	mature; ripe; to mature; to ripen; Taiwan pr. [chéng shóu]
成员	chéng yuán	戈	member
成长	chéng zhǎng	戈	to mature; to grow; growth
城	chéng	土	city walls; city; town
城市	chéng shì	土	city; town
程度	chéng dù	禾	degree; level; extent
持续	chí xù	扌	to continue; to persist; to last
充满	chōng mǎn	儿	full of; brimming with; very full
初	chū	刀	at first; (at the) beginning; first
初步	chū bù	刀	initial; preliminary; tentative
初级	chū jí	刀	junior; primary
初一	chū yī	刀	first day of lunar month; New Year's Day; first year in junior middle school
初中	chū zhōng	刀	junior high school (abbr. for 初级中学)
除了	chú le	阝	besides; apart from (... also...); in addition to
处理	chǔ lǐ	夂	to handle; to deal with; to punish; to treat sth by a special process; to process
传	chuán	亻	to pass on; to spread; to transmit
传播	chuán bō	亻	to disseminate; to propagate; to spread
传来	chuán lái	亻	(of a sound) to come through; to be heard; (of news) to arrive
传说	chuán shuō	亻	legend; folk tale; to repeat from mouth to mouth; they say that...
创新	chuàng xīn	刂	to bring forth new ideas; to blaze new trails; innovation
创业	chuàng yè	刂	to begin an undertaking; to start a major task; to initiate
创造	chuàng zào	刂	to create; to bring about; to produce
创作	chuàng zuò	刂	to create; to produce; to write
从来	cóng lái	人	always; at all times; never (if used in negative sentence)
从前	cóng qián	人	previously; formerly; once upon a time
从事	cóng shì	人	to go for; to engage in; to undertake
村	cūn	木	village
存	cún	子	to exist; to deposit; to store
存在	cún zài	子	to exist; to be; existence
错误	cuò wù	钅	mistaken; false; wrong; error; mistake
达到	dá dào	辶	to reach; to achieve; to attain
打破	dǎ pò	扌	to break; to smash
打听	dǎ ting	扌	to ask about; to make some inquiries; to ask around
大夫	dà fū	大	senior official (in imperial China)
大概	dà gài	大	roughly; probably; rough
大使馆	dà shǐ guǎn	大	embassy
大约	dà yuē	大	approximately; probably
代	dài	亻	to substitute; to act on behalf of others; to replace
代表	dài biǎo	亻	representative; delegate; to represent
代表团	dài biǎo tuán	亻	delegation
带动	dài dòng	巾	to spur; to provide impetus; to drive
带领	dài lǐng	巾	to guide; to lead
单元	dān yuán	丷	unit (forming an entity); element; (in a residential building) entrance or staircase
当初	dāng chū	⺌	at that time; originally
当地	dāng dì	⺌	local
当然	dāng rán	⺌	only natural; as it should be; certainly
当中	dāng zhōng	⺌	among; in the middle; in the center
刀	dāo	刀	knife; blade; single-edged sword
导演	dǎo yǎn	寸	to direct; director (film etc)
到达	dào dá	刂	to reach; to arrive
到底	dào dǐ	刂	finally; in the end; when all is said and done
地区	dì qū	土	local; regional; district (not necessarily formal administrative unit)
得分	dé fēn	彳	to score
等待	děng dài	⺮	to wait; to wait for
底下	dǐ xia	广	the location below sth; afterwards
电视剧	diàn shì jù	曰	TV series; TV drama
电视台	diàn shì tái	曰	television station
电台	diàn tái	曰	transmitter-receiver; broadcasting station; radio station
电子邮件	diàn zǐ yóu jiàn	曰	email
调	diào	讠	to transfer; to move (troops or cadres); to investigate
调查	diào chá	讠	investigation; inquiry; to investigate
调整	tiáo zhěng	讠	to adjust; adjustment; revision
订	dìng	讠	to agree; to conclude; to draw up
定期	dìng qī	宀	at set dates; at regular intervals; periodic
东部	dōng bù	一	the east; eastern part
动力	dòng lì	力	motive power; force; (fig.) motivation
动人	dòng rén	力	touching; moving
读者	dú zhě	讠	reader
短处	duǎn chù	矢	shortcoming; defect; fault
短裤	duǎn kù	矢	short pants; shorts
短期	duǎn qī	矢	short term; short-term
断	duàn	斤	to break; to snap; to cut off
队员	duì yuán	阝	team member
对待	duì dài	寸	to treat; treatment
对方	duì fāng	寸	the other person; the other side; the other party
对手	duì shǒu	寸	opponent; rival; competitor
对象	duì xiàng	寸	target; object; partner; boyfriend; girlfriend
顿	dùn	页	to stop; to pause; to arrange
发表	fā biǎo	又	to issue; to publish
发出	fā chū	又	to issue (an order, decree etc); to send out; to dispatch; to produce (a sound); to let out (a laugh)
发达	fā dá	又	well-developed; flourishing; to develop; to promote; to expand; (literary) to achieve fame and fortune; to prosper
发动	fā dòng	又	to start; to launch; to unleash
发明	fā míng	又	to invent; an invention
发生	fā shēng	又	to happen; to occur; to take place; to break out
发送	fā sòng	又	to transmit; to dispatch; to issue (an official document or credential)
发言	fā yán	又	to make a speech; statement; utterance
发展	fā zhǎn	又	development; growth; to develop
反对	fǎn duì	又	to oppose; to be against; to object to
反复	fǎn fù	又	variant of 反复
反应	fǎn yìng	又	to react; to respond; reaction
反正	fǎn zhèng	又	anyway; in any case; to come over from the enemy's side
范围	fàn wéi	艹	range; scope; limit
方式	fāng shì	方	way; manner; style; mode; pattern
防	fáng	阝	to protect; to defend; to guard against
防止	fáng zhǐ	阝	to prevent; to guard against; to take precautions
房东	fáng dōng	户	landlord
房屋	fáng wū	户	house; building
房租	fáng zū	户	rent for a room or house
访问	fǎng wèn	讠	to visit; to call on; to interview
放到	fàng dào	攵	Put in
飞行	fēi xíng	飞	(of planes etc) to fly; flying; flight
费	fèi	贝	to cost; to spend; fee
费用	fèi yòng	贝	cost; expenditure; expense
分别	fēn bié	刀	to part; to leave each other; to distinguish; to tell apart; difference; distinction
分配	fēn pèi	刀	to distribute; to assign; to allocate
分组	fēn zǔ	刀	to divide into groups; group (formed from a larger group); subgroup
丰富	fēng fù	丨	to enrich; rich; plentiful
风险	fēng xiǎn	风	risk; hazard
否定	fǒu dìng	口	to negate; to deny; to reject
否认	fǒu rèn	口	to declare to be untrue; to deny
服务员	fú wù yuán	月	waiter; waitress; attendant
服装	fú zhuāng	月	dress; clothing; costume
福	fú	礻	good fortune; happiness; luck
父母	fù mǔ	父	father and mother; parents
父亲	fù qīn	父	father; also pr. [fù qin]
付	fù	亻	to pay; to hand over to; classifier for pairs or sets of things
负责	fù zé	贝	to be in charge of; to take responsibility for; to be to blame
复印	fù yìn	夊	to photocopy; to duplicate a document
复杂	fù zá	夊	complicated; complex
富	fù	宀	rich; abundant; wealthy
改进	gǎi jìn	攵	to improve; to make better; improvement
改造	gǎi zào	攵	to transform; to reform; to remodel
概念	gài niàn	木	concept; idea
赶	gǎn	走	to overtake; to catch up with; to hurry; to rush; to try to catch (the bus etc)
赶到	gǎn dào	走	to hurry (to some place)
赶紧	gǎn jǐn	走	hurriedly; without delay
赶快	gǎn kuài	走	quickly; at once
敢	gǎn	攵	to dare; daring; (polite) may I venture
感冒	gǎn mào	心	to catch cold; (common) cold; (coll.) to be interested in (often used in the negative)
感情	gǎn qíng	心	emotion; sentiment; affection
感受	gǎn shòu	心	to sense; perception; to feel (through the senses)
干吗	gàn má	十	see 干嘛
高速	gāo sù	高	high speed; expressway (abbr. for 路)
高速公路	gāo sù gōng lù	高	expressway; highway; freeway
告别	gào bié	口	to leave; to part from; to bid farewell to; to say goodbye to
歌迷	gē mí	欠	fan of a singer
歌声	gē shēng	欠	singing voice; fig. original voice of a poet
歌手	gē shǒu	欠	singer
个人	gè rén	丨	individual; personal; oneself
个性	gè xìng	丨	individuality; personality
各	gè	口	each; every
各地	gè dì	口	in all parts of (a country); various regions
各位	gè wèi	口	everybody; all (guests, colleagues etc); all of you
各种	gè zhǒng	口	every kind of; all kinds of; various
各自	gè zì	口	each; respective; apiece
根本	gēn běn	木	fundamental; basic; root
更加	gèng jiā	曰	more (than sth else); even more
工厂	gōng chǎng	工	factory
工程师	gōng chéng shī	工	engineer
工夫	gōng fū	工	(old) laborer
工具	gōng jù	工	tool; instrument; utensil
工业	gōng yè	工	industry
工资	gōng zī	工	wages; pay
公布	gōng bù	八	to announce; to make public; to publish
公共	gōng gòng	八	public; common; communal
公开	gōng kāi	八	open; overt; public; to make public; to release
公民	gōng mín	八	citizen
公务员	gōng wù yuán	八	functionary; office-bearer
功夫	gōng fu	力	skill; art; kung fu
功课	gōng kè	力	homework; assignment; task
功能	gōng néng	力	function; capability
共同	gòng tóng	八	common; joint; jointly
共有	gòng yǒu	八	to have altogether; in all
姑娘	gū niang	女	girl; young woman; young lady
古	gǔ	口	ancient; old; paleo-
古代	gǔ dài	口	ancient times
故乡	gù xiāng	攵	home; homeland; native place
挂	guà	扌	to hang or suspend (from a hook etc); to hang up (the phone); (of a line) to be dead
关系	guān xi	丷	relation; relationship; to concern
关注	guān zhù	丷	to pay attention to; to follow sth closely; to follow (on social media)
观察	guān chá	见	to observe; to watch; to survey
观看	guān kàn	见	to watch; to view
观念	guān niàn	见	notion; thought; concept
观众	guān zhòng	见	spectators; audience; visitors (to an exhibition etc)
管	guǎn	⺮	variant of 管
管理	guǎn lǐ	⺮	to supervise; to manage; to administer
光	guāng	儿	light; ray; bright; shiny; only; merely
光明	guāng míng	儿	light; radiance; (fig.) bright (prospects etc)
广播	guǎng bō	广	broadcast; broadcasting; to broadcast
广大	guǎng dà	广	(of an area) vast or extensive; large-scale; widespread
规定	guī dìng	见	to stipulate; to specify; to prescribe; to fix (a price); to set (a quota); regulations; rules; provisions; stipulations
规范	guī fàn	见	norm; standard; specification
国内	guó nèi	囗	domestic; internal (to a country); civil
国庆	Guó qìng	囗	National Day
果然	guǒ rán	木	really; sure enough; as expected
果汁	guǒ zhī	木	fruit juice
过程	guò chéng	辶	course of events; process
哈哈	hā hā	口	(onom.) laughing out loud
海关	hǎi guān	氵	customs (i.e. border crossing inspection)
害怕	hài pà	宀	to be afraid; to be scared
好好	hǎo hǎo	女	well; carefully; nicely
好奇	hào qí	女	inquisitive; curious; inquisitiveness
合	gě	口	100 ml; one-tenth of a peck; measure for dry grain equal to one-tenth of sheng 升 or liter, or one-hundredth dou 斗
合法	hé fǎ	口	lawful; legitimate; legal
合格	hé gé	口	to meet the standard required; qualified; eligible (voter etc)
合理	hé lǐ	口	rational; reasonable; sensible; fair
合作	hé zuò	口	to cooperate; to collaborate; to work together
和平	hé píng	口	peace; peaceful
红茶	hóng chá	纟	black tea
红酒	hóng jiǔ	纟	red wine
后果	hòu guǒ	口	consequences; aftermath
后面	hòu mian	口	the back; the rear; the last bit; behind; near the end; at the back; later; afterwards
后年	hòu nián	口	the year after next
互联网	Hù lián wǎng	二	Internet
互相	hù xiāng	二	each other; mutually; mutual
华人	Huá rén	十	ethnic Chinese person or people
化	huā	匕	variant of 花
划船	huá chuán	刂	to row a boat; rowing boat; rowing (sport)
话剧	huà jù	讠	stage play; modern drama
话题	huà tí	讠	subject (of a talk or conversation); topic
环	huán	王	ring; hoop; loop
环保	huán bǎo	王	environmental protection; environmentally friendly; abbr. for 环境保护
环境	huán jìng	王	environment; circumstances; surroundings
欢乐	huān lè	欠	gaiety; gladness; glee
会议	huì yì	人	meeting; conference
会员	huì yuán	人	member
活	huó	氵	to live; alive; living
火	huǒ	火	fire; urgent; ammunition
机器	jī qì	木	machine
积极	jī jí	禾	active; energetic; vigorous
积极性	jī jí xìng	禾	zeal; initiative; enthusiasm
基本	jī běn	土	basic; fundamental; main
基本上	jī běn shang	土	basically; on the whole
基础	jī chǔ	土	base; foundation; basis; basic; fundamental
及时	jí shí	又	timely; at the right time; promptly; without delay
极了	jí le	木	extremely; exceedingly
集体	jí tǐ	隹	collective (decision); joint (effort); a group
集中	jí zhōng	隹	to concentrate; to centralize; to focus
计算	jì suàn	讠	to count; to calculate; to compute
记录	jì lù	讠	to record; record (written account); note-taker
记者	jì zhě	讠	reporter; journalist
纪录	jì lù	纟	variant of 记录 (but in Taiwan, not for the verb sense "to record")
纪念	jì niàn	纟	to commemorate; to honor the memory of; memento; keepsake; souvenir
技术	jì shù	扌	technology; technique; skill
继续	jì xù	纟	to continue; to proceed with; to go on with
加工	jiā gōng	力	to process; processing; working (of machinery)
加快	jiā kuài	力	to accelerate; to speed up
加强	jiā qiáng	力	to reinforce; to strengthen; to enhance
家具	jiā jù	宀	furniture
家属	jiā shǔ	宀	family member; (family) dependent
家乡	jiā xiāng	宀	hometown; native place
价格	jià gé	亻	price
价钱	jià qian	亻	price
价值	jià zhí	亻	value; worth; fig. values (ethical, cultural etc)
架	jià	木	to support; frame; rack
坚持	jiān chí	土	to persevere with; to persist in; to insist on
坚决	jiān jué	土	firm; resolute; determined
坚强	jiān qiáng	土	staunch; strong
简单	jiǎn dān	⺮	simple; not complicated
简直	jiǎn zhí	⺮	simply; really
建	jiàn	廴	to establish; to found; to set up
建成	jiàn chéng	廴	to establish; to build
建立	jiàn lì	廴	to establish; to set up; to found
建设	jiàn shè	廴	to build; to construct; to establish; to develop; to institute
建议	jiàn yì	廴	to propose; to suggest; to recommend; proposal; suggestion; recommendation
将近	jiāng jìn	丬	almost; nearly; close to
将来	jiāng lái	丬	in the future; future; the future
交费	jiāo fèi	亠	to pay a fee
交警	jiāo jǐng	亠	traffic police (abbr. for 察)
交流	jiāo liú	亠	to exchange; exchange; communication
交往	jiāo wǎng	亠	to associate (with); to have contact (with); to hang out (with)
交易	jiāo yì	亠	to deal; to trade; to transact; transaction; deal
较	jiào	车	to compare; to dispute; compared to
教材	jiào cái	攵	teaching material
教练	jiào liàn	攵	instructor; sports coach; trainer
接待	jiē dài	扌	to receive (a visitor); to admit (allow sb to enter)
接近	jiē jìn	扌	to approach; to get close to
节约	jié yuē	艹	to economize; to conserve (resources); economy
结合	jié hé	纟	to combine; to link; to integrate
结婚	jié hūn	纟	to marry; to get married
结实	jiē shí	纟	to bear fruit
结束	jié shù	纟	termination; to finish; to end
解决	jiě jué	角	to solve; to resolve; to settle (a problem); to eliminate; to wipe out (an enemy, bandits etc)
解开	jiě kāi	角	to untie; to undo; to solve (a mystery)
金	jīn	金	gold; chemical element Au; generic term for lustrous and ductile metals
金牌	jīn pái	金	gold medal
仅	jǐn	亻	barely; only; merely
仅仅	jǐn jǐn	亻	barely; only; merely
尽量	jǐn liàng	尸	as much as possible; to the greatest extent
紧	jǐn	糸	tight; strict; close at hand
紧急	jǐn jí	糸	urgent; emergency
紧张	jǐn zhāng	糸	nervous; keyed up; intense
近期	jìn qī	辶	near in time; in the near future; very soon
进步	jìn bù	辶	progress; improvement; to improve; to progress
进一步	jìn yī bù	辶	to go a step further; (develop, understand, improve etc) more; further
进展	jìn zhǎn	辶	to make headway; to make progress
京剧	Jīng jù	亠	Beijing opera
经济	jīng jì	纟	economy; economic
经历	jīng lì	纟	experience; to experience; to go through
经验	jīng yàn	纟	experience; to experience
经营	jīng yíng	纟	to engage in (business etc); to run; to operate
精彩	jīng cǎi	米	wonderful; marvelous; brilliant
精神	jīng shén	米	spirit; mind; consciousness
景色	jǐng sè	日	scenery; scene; landscape
警察	jǐng chá	言	police; police officer
静	jìng	青	still; calm; quiet
久	jiǔ	丿	(long) time; (long) duration of time
旧	jiù	日	old; opposite: new 新; former
救	jiù	攵	variant of 救
就是	jiù shì	尢	exactly; precisely; only; simply; just; (used correlatively with 也) even; even if
就业	jiù yè	尢	to get a job; employment
举办	jǔ bàn	丶	to conduct; to hold
具体	jù tǐ	八	concrete; definite; specific
具有	jù yǒu	八	to have; to possess
剧场	jù chǎng	刂	theater
据说	jù shuō	扌	it is said that; reportedly
决定	jué dìng	冫	to decide (to do something); to resolve; decision
决赛	jué sài	冫	finals (of a competition)
决心	jué xīn	冫	determination; resolution; determined
绝对	jué duì	纟	absolute; unconditional
咖啡	kā fēi	口	coffee (loanword)
开发	kāi fā	廾	to exploit (a resource); to open up (for development); to develop
开放	kāi fàng	廾	to bloom; to open; to be open (to the public)
开始	kāi shǐ	廾	to begin; beginning; to start
开业	kāi yè	廾	to open a business; to open a practice; open (for business)
开展	kāi zhǎn	廾	to launch; to develop; to unfold
看起来	kàn qǐ lai	目	seemingly; apparently; looks as if
看上去	kàn shang qu	目	it would appear; it seems (that)
考验	kǎo yàn	耂	to test; to put to the test; trial
科技	kē jì	禾	science and technology
可靠	kě kào	口	reliable
可乐	kě lè	口	amusing; entertaining; (loanword) cola
克服	kè fú	儿	(try to) overcome (hardships etc); to conquer; to put up with
客观	kè guān	宀	objective; impartial
课程	kè chéng	讠	course; academic program
空	kōng	穴	empty; air; sky
空调	kōng tiáo	穴	air conditioning; air conditioner (including units that have a heating mode)
空儿	kòng r	穴	spare time; free time
恐怕	kǒng pà	心	fear; to dread; I'm afraid that...
裤子	kù zi	衤	variant of 裤子, trousers; pants
快速	kuài sù	忄	fast; high-speed; rapid
困	kùn	囗	to trap; to surround; hard-pressed
困难	kùn nan	囗	difficult; challenging; straitened circumstances
浪费	làng fèi	氵	to waste; to squander
老百姓	lǎo bǎi xìng	老	ordinary people; the "person in the street"
老板	lǎo bǎn	老	variant of 老板
老太太	lǎo tài tai	老	elderly lady (respectful); esteemed mother
老头儿	lǎo tóu r	老	see 老头子
乐	lè	丿	happy; cheerful; to laugh
乐队	yuè duì	丿	band; pop group
乐观	lè guān	丿	optimistic; hopeful
类	lèi	大	kind; type; class
类似	lèi sì	大	similar; analogous
离婚	lí hūn	禸	to divorce
里面	lǐ miàn	里	inside; interior; also pr. [lǐ mian]
理发	lǐ fà	王	to get a haircut; to have one's hair done; to cut (sb's) hair; to give (sb) a haircut
理解	lǐ jiě	王	to comprehend; to understand
理论	lǐ lùn	王	theory; to argue; to take notice of
理由	lǐ yóu	王	reason; grounds; justification
力	lì	力	power; force; strength
力量	lì liang	力	power; force; strength
立刻	lì kè	立	forthwith; immediate; prompt
利用	lì yòng	刂	to exploit; to make use of; to use
连	lián	辶	to link; to join; to connect
连忙	lián máng	辶	promptly; at once
连续	lián xù	辶	continuous; in a row; serial
连续剧	lián xù jù	辶	serialized drama; dramatic series; show in parts
联合	lián hé	耳	to combine; to join; unite
联合国	Lián hé guó	耳	United Nations
联系	lián xì	耳	variant of 联系
凉水	liáng shuǐ	冫	cool water; unboiled water
领	lǐng	页	neck; collar; to lead
领导	lǐng dǎo	页	lead; leading; to lead
领先	lǐng xiān	页	to lead; to be in front
另外	lìng wài	口	additional; in addition; besides
另一方面	lìng yī fāng miàn	口	on the other hand; another aspect
留学	liú xué	田	to study abroad
龙	lóng	龙	dragon; imperial
录	lù	彐	to carve wood
录音	lù yīn	彐	to record (sound); sound recording
路线	lù xiàn	足	itinerary; route; political line (e.g. right revisionist road)
旅馆	lǚ guǎn	方	hotel
旅行社	lǚ xíng shè	方	travel agency
绿茶	lǜ chá	纟	green tea; (slang) (of a girl) seemingly innocent and charming but actually calculating and manipulative; a girl who has these qualities
乱	luàn	乚	in confusion or disorder; in a confused state of mind; disorder
落后	luò hòu	艹	to fall behind; to lag (in technology etc); backward
麻烦	má fan	麻	trouble; inconvenience; inconvenient; troublesome; annoying; to bother sb; to put sb to trouble
马	mǎ	马	horse; horse or cavalry piece in Chinese chess; knight in Western chess
满足	mǎn zú	氵	to satisfy; to meet (the needs of); satisfied
慢慢	màn màn	忄	slowly
毛病	máo bìng	毛	fault; defect; shortcomings
没用	méi yòng	氵	useless
媒体	méi tǐ	女	media, esp. news media
每	měi	母	each; every
美	měi	羊	beautiful; very satisfactory; good; to beautify
美好	měi hǎo	羊	beautiful; fine
美丽	měi lì	羊	beautiful
美食	měi shí	羊	culinary delicacy; fine food; gourmet food
美术	měi shù	羊	art; fine arts; painting
美元	Měi yuán	羊	American dollar; US dollar
迷	mí	辶	to bewilder; crazy about; fan
面对	miàn duì	面	to face; to confront
面积	miàn jī	面	area (of a floor, piece of land etc); surface area; tract of land
民间	mín jiān	民	among the people; popular; folk
民族	mín zú	民	nationality; ethnic group
明确	míng què	日	clear-cut; definite; explicit; to clarify; to specify; to make definite
明显	míng xiǎn	日	clear; distinct; obvious
命运	mìng yùn	口	fate; destiny
某	mǒu	木	some; a certain; sb or sth indefinite
母亲	mǔ qīn	母	mother; also pr. [mǔ qin]
木头	mù tou	木	slow-witted; blockhead; log (of wood, timber etc)
目标	mù biāo	目	target; goal; objective
目前	mù qián	目	at the present time; currently
奶茶	nǎi chá	女	milk tea
男子	nán zǐ	田	a man; a male
南部	nán bù	十	southern part
难道	nán dào	又	don't tell me ...; could it be that...?
难度	nán dù	又	degree of difficulty
内	nèi	入	inside; inner; internal
内容	nèi róng	入	content; substance; details
内心	nèi xīn	入	heart; innermost being; (math.) incenter
能不能	néng bùnéng	⺼	Can you
能力	néng lì	⺼	capability; ability
年初	nián chū	干	beginning of the year
年代	nián dài	干	a decade of a century (e.g. the Sixties); age; era
年底	nián dǐ	干	the end of the year; year-end
年纪	nián jì	干	age
念	niàn	心	variant of 念, to read aloud
牛	niú	牛	ox; cow; bull
农村	nóng cūn	冖	rural area; village
农民	nóng mín	冖	peasant; farmer
农业	nóng yè	冖	agriculture; farming
女子	nǚ zǐ	女	woman; female
暖和	nuǎn huo	日	warm; nice and warm
拍	pāi	扌	to pat; to clap; to slap
排名	pái míng	扌	to rank (1st, 2nd etc); ranking
牌子	pái zi	片	sign; trademark; brand
派	pài	氵	clique; school; group
判断	pàn duàn	刂	to judge; to determine; judgment
胖	pán	⺼	healthy; at ease
跑步	pǎo bù	足	to run; to jog; (military) to march at the double
配	pèi	酉	to join; to fit; to mate
配合	pèi hé	酉	matching; fitting in with; compatible with
批评	pī píng	扌	to criticize; criticism
批准	pī zhǔn	扌	to approve; to ratify
皮	pí	皮	leather; skin; fur
皮包	pí bāo	皮	handbag; briefcase
啤酒	pí jiǔ	口	beer (loanword)
票价	piào jià	示	ticket price; fare; admission fee
评价	píng jià	讠	to evaluate; to assess
苹果	píng guǒ	艹	apple
破	pò	石	broken; damaged; worn out
破坏	pò huài	石	destruction; damage; to wreck
普遍	pǔ biàn	日	universal; general; widespread
普及	pǔ jí	日	to spread extensively; to generalize; widespread
期	qī	月	variant of 期; period; cycle
齐	qí	齐	neat; even; level with
其次	qí cì	八	next; secondly
其实	qí shí	八	actually; in fact; really
奇怪	qí guài	大	strange; odd; to marvel
气候	qì hòu	气	(meteorology) climate; (fig.) climate; prevailing conditions (in human affairs)
千万	qiān wàn	十	ten million; countless; many
前后	qián hòu	刂	around; from beginning to end; all around
前进	qián jìn	刂	to go forward; to forge ahead; to advance
前面	qián miàn	刂	ahead; in front; preceding
前往	qián wǎng	刂	to leave for; to proceed towards; to go to
强	jiàng	弓	stubborn; unyielding
强大	qiáng dà	弓	large; formidable; powerful
强调	qiáng diào	弓	to emphasize (a statement); to stress
强烈	qiáng liè	弓	strong; intense
桥	qiáo	木	bridge
巧	qiǎo	工	opportunely; coincidentally; as it happens
亲	qīn	立	parent; one's own (flesh and blood); relative
亲切	qīn qiè	立	amiable; cordial; close and dear
亲人	qīn rén	立	one's close relatives
亲自	qīn zì	立	personally; in person; oneself
情感	qíng gǎn	忄	feeling; emotion; to move (emotionally)
情况	qíng kuàng	忄	circumstances; state of affairs; situation
请教	qǐng jiào	讠	to ask for guidance; to consult
庆祝	qìng zhù	广	to celebrate
球迷	qiú mí	王	fan (ball sports)
区	qū	匸	area; region; district
区别	qū bié	匸	difference; to distinguish; to discriminate
取消	qǔ xiāo	又	to cancel; cancellation
去世	qù shì	厶	to pass away; to die
全场	quán chǎng	入	everyone present; the whole audience; across-the-board
全面	quán miàn	入	all-around; comprehensive; total
全球	quán qiú	入	entire; total; global
缺	quē	缶	deficiency; lack; scarce
缺点	quē diǎn	缶	weak point; fault; shortcoming
缺少	quē shǎo	缶	lack; shortage of; shortfall
确保	què bǎo	石	to ensure; to guarantee
确定	què dìng	石	definite; certain; fixed
确实	què shí	石	indeed; really; reliable
裙子	qún zi	衤	skirt
群	qún	羊	variant of 群
热爱	rè ài	灬	to love ardently; to adore
热烈	rè liè	灬	enthusiastic; ardent; warm
人才	rén cái	人	talent; talented person; looks
人工	rén gōng	人	artificial; manpower; manual work
人类	rén lèi	人	humanity; human race; mankind
人民	rén mín	人	the people
人民币	rén mín bì	人	Renminbi (RMB); Chinese Yuan (CNY)
人群	rén qún	人	crowd
人生	rén shēng	人	life (one's time on earth)
人员	rén yuán	人	staff; crew; personnel
认出	rèn chū	讠	recognition; to recognize
认得	rèn de	讠	to recognize; to remember sth (or sb) on seeing it; to know
认可	rèn kě	讠	to approve; approval; acknowledgment
任	rèn	亻	to assign; to appoint; to take up a post
任何	rèn hé	亻	any; whatever; whichever
任务	rèn wu	亻	mission; assignment; task; duty; role
仍	réng	亻	still; yet; to remain; (literary) frequently; often
仍然	réng rán	亻	still; as before; yet
日常	rì cháng	日	day-to-day; daily; everyday
容易	róng yì	宀	easy; straightforward; likely; liable to; apt to
如何	rú hé	女	how; what way; what
散步	sàn bù	攵	to take a walk; to go for a walk
沙发	shā fā	氵	sofa (loanword); (Internet slang) the first reply or replier to a forum post
沙子	shā zi	氵	sand; grit
伤	shāng	亻	to injure; injury; wound
伤心	shāng xīn	亻	to grieve; to be broken-hearted; to feel deeply hurt
商品	shāng pǐn	口	commodity; goods; merchandise
商业	shāng yè	口	business; trade; commerce
上来	shàng lái	一	to come up; to approach; (verb complement indicating success)
上面	shàng miàn	一	on top of; above-mentioned; also pr. [shàng mian]
上去	shàng qù	一	to go up
上升	shàng shēng	一	to rise; to go up; to ascend
上衣	shàng yī	一	jacket; upper outer garment
设备	shè bèi	讠	equipment; facilities; installations
设计	shè jì	讠	to design; to plan; design; plan
设立	shè lì	讠	to set up; to establish
社会	shè huì	礻	society
身份证	shēn fèn zhèng	身	identity card; ID
深	shēn	氵	old variant of 深
深刻	shēn kè	氵	profound; deep; deep-going
深入	shēn rù	氵	to penetrate deeply; thorough
升	shēng	十	to ascend; to rise to the rank of; to promote
生产	shēng chǎn	生	to produce; to manufacture; to give birth to a child
生存	shēng cún	生	to exist; to survive
生动	shēng dòng	生	vivid; lively
生命	shēng mìng	生	life (as the characteristic of living beings); living being; creature
生意	shēng yì	生	life force; vitality
生长	shēng zhǎng	生	to grow; to grow up; to be brought up
声明	shēng míng	士	to state; to declare; statement
胜	shèng	⺼	victory; success; to beat
胜利	shèng lì	⺼	victory
失去	shī qù	大	to lose
石头	shí tou	石	stone
石油	shí yóu	石	oil; petroleum
时	shí	日	old variant of 时
时代	shí dài	日	age; era; epoch
时刻	shí kè	日	time; juncture; moment
实际上	shí jì shàng	宀	in fact; in reality; as a matter of fact
实力	shí lì	宀	strength
实行	shí xíng	宀	to implement; to carry out; to put into practice
实验	shí yàn	宀	experiment; test; experimental
实验室	shí yàn shì	宀	laboratory
食品	shí pǐn	食	foodstuff; food; provisions
使	shǐ	亻	to make; to cause; to enable
始终	shǐ zhōng	女	from beginning to end; all along
世纪	shì jì	一	century
世界	shì jiè	一	world
世界杯	Shì jiè bēi	一	World Cup
市场	shì chǎng	巾	marketplace; market (also in abstract)
事故	shì gù	亅	accident
事件	shì jiàn	亅	event; happening; incident
事实	shì shí	亅	fact
事实上	shì shí shàng	亅	in fact; in reality; actually
事业	shì yè	亅	undertaking; project; activity
试题	shì tí	讠	exam question; test topic
试验	shì yàn	讠	experiment; test; to experiment
室	shì	宀	room; work unit; grave
适合	shì hé	辶	to fit; to suit
适应	shì yìng	辶	to adapt; to fit; to suit
适用	shì yòng	辶	to be applicable
收费	shōu fèi	攵	to charge a fee
收看	shōu kàn	攵	to watch (a TV program)
收听	shōu tīng	攵	to listen to (a radio broadcast)
收音机	shōu yīn jī	攵	radio
手续	shǒu xù	手	procedure; formalities
手指	shǒu zhǐ	手	finger
首都	shǒu dū	首	capital (city)
首先	shǒu xiān	首	first (of all); in the first place
受	shòu	又	to receive; to accept; to suffer
受伤	shòu shāng	又	to sustain injuries; wounded (in an accident etc); harmed
书架	shū jià	丨	bookshelf
输	shū	车	to lose; to be beaten; (bound form) to transport; (literary) to donate; to contribute
输入	shū rù	车	to import; to input
熟人	shú rén	灬	acquaintance; friend
属	shǔ	尸	category; genus (taxonomy); family members
属于	shǔ yú	尸	to be classified as; to belong to; to be part of
束	shù	木	to bind; bunch; bundle
数量	shù liàng	攵	amount; quantity; quantitative
双	shuāng	又	two; double; pair
双方	shuāng fāng	又	bilateral; both sides; both parties involved
思想	sī xiǎng	心	thought; thinking; idea
死	sǐ	歹	to die; impassable; uncrossable
速度	sù dù	辶	speed; rate; velocity
随	suí	阝	to follow; to comply with; varying according to...
所	suǒ	户	actually; place; classifier for houses, small buildings, institutions etc
所长	suǒ cháng	户	what one is good at
台	tái	口	(classical) you (in letters); variant of 台
谈	tán	讠	to speak; to talk; to converse
谈话	tán huà	讠	to talk (with sb); to have a conversation; talk
谈判	tán pàn	讠	to negotiate; negotiation; talks
汤	shāng	氵	rushing current
糖	táng	米	sugar; sweets; candy
特色	tè sè	牛	characteristic; distinguishing feature or quality
提前	tí qián	扌	to shift to an earlier date; to do sth ahead of time; in advance
提问	tí wèn	扌	to question; to quiz; to grill
题目	tí mù	页	subject; title; topic
体会	tǐ huì	亻	to know from experience; to learn through experience; to realize
体现	tǐ xiàn	亻	to embody; to reflect; to incarnate
体验	tǐ yàn	亻	to experience for oneself
天空	tiān kōng	大	sky
甜	tián	甘	sweet
跳	tiào	足	to jump; to hop; to skip over
跳高	tiào gāo	足	high jump (athletics)
跳舞	tiào wǔ	足	to dance
跳远	tiào yuǎn	足	long jump (athletics)
铁	tiě	钅	iron (metal); arms; weapons
铁路	tiě lù	钅	railroad; railway
听力	tīng lì	口	hearing; listening ability
听众	tīng zhòng	口	audience; listeners
停止	tíng zhǐ	亻	to stop; to halt; to cease
通常	tōng cháng	辶	regular; usual; normal
通信	tōng xìn	辶	to correspond (by letter etc); to communicate; communication
同意	tóng yì	口	to agree; to consent; to approve
痛	tòng	疒	ache; pain; sorrow
痛苦	tòng kǔ	疒	pain; suffering; painful
头脑	tóu nǎo	大	brains; mind; skull
突出	tū chū	穴	prominent; outstanding; to give prominence to
突然	tū rán	穴	sudden; abrupt; unexpected
图	tú	囗	diagram; picture; drawing
图画	tú huà	囗	drawing; picture
土	tǔ	土	earth; dust; clay
团	tuán	囗	round; lump; ball
团结	tuán jié	囗	to unite; unity; solidarity
团体	tuán tǐ	囗	group; organization; team
推动	tuī dòng	扌	to push (e.g. for acceptance of a plan); to promote; to give impetus to
推广	tuī guǎng	扌	to extend; to spread; to popularize
推进	tuī jìn	扌	to impel; to carry forward; to push on
推开	tuī kāi	扌	to push open (a gate etc); to push away; to reject
退	tuì	辶	to retreat; to withdraw; to reject; to return (sth); to decline
退出	tuì chū	辶	to withdraw; to abort; to quit
退休	tuì xiū	辶	to retire (from the workforce); to go into retirement
外交	wài jiāo	夕	diplomacy; diplomatic; foreign affairs
外面	wài miàn	夕	outside (also pr. [wài mian] for this sense); surface; exterior
外文	wài wén	夕	foreign language (written)
完美	wán měi	宀	perfect
完善	wán shàn	宀	(of systems, facilities etc) comprehensive; well-developed; excellent
完整	wán zhěng	宀	complete; intact
玩具	wán jù	王	plaything; toy
往往	wǎng wǎng	彳	usually; in many cases; more often than not
危害	wēi hài	㔾	to jeopardize; to harm; to endanger
危险	wēi xiǎn	㔾	danger; dangerous
围	wéi	囗	to encircle; to surround; all around
伟大	wěi dà	亻	huge; great; grand; worthy of the greatest admiration; important (contribution etc)
卫生	wèi shēng	乛	health; hygiene; sanitation
卫生间	wèi shēng jiān	乛	bathroom; toilet; WC
为了	wèi le	丶	for; for the purpose of; in order to
温暖	wēn nuǎn	氵	warm
文化	wén huà	文	culture; civilization; cultural
文件	wén jiàn	文	document; file
文明	wén míng	文	civilized; civilization; culture
文学	wén xué	文	literature
文章	wén zhāng	文	article; essay; literary works
文字	wén zì	文	character; script; writing
握手	wò shǒu	扌	to shake hands
屋子	wū zi	尸	house; room
武器	wǔ qì	止	weapon; arms
武术	wǔ shù	止	military skill or technique (in former times); all kinds of martial art sports (some claiming spiritual development); self-defense
舞台	wǔ tái	舛	(lit. and fig.) stage; arena
希望	xī wàng	巾	to hope; a hope; a wish
系	xì	糸	to connect; to relate to; to tie up
西部	xī bù	西	western part
下来	xià lai	一	to come down; (completed action marker); (after verb of motion, indicates motion down and towards us, also fig.)
下面	xià miàn	一	below; under; next
下去	xià qù	一	to go down; to descend; to go on
先进	xiān jìn	儿	advanced (technology); to advance
显得	xiǎn de	日	to seem; to look; to appear
显然	xiǎn rán	日	clearly; evidently; obviously
显示	xiǎn shì	日	to show; to illustrate; to display
现场	xiàn chǎng	王	the scene (of a crime, accident etc); (on) the spot; (at) the site
现代	xiàn dài	王	modern times; modern age; modern era
现代化	xiàn dài huà	王	modernization
现金	xiàn jīn	王	cash
现实	xiàn shí	王	reality; actuality; real
现象	xiàn xiàng	王	phenomenon; appearance
线	xiàn	纟	variant of 线
相比	xiāng bǐ	目	to compare
相当	xiāng dāng	目	equivalent to; appropriate; considerably
相关	xiāng guān	目	related; relevant; pertinent
相互	xiāng hù	目	each other; mutual
相似	xiāng sì	目	similar; alike
香	xiāng	香	fragrant; sweet smelling; aromatic
香蕉	xiāng jiāo	香	banana
消费	xiāo fèi	氵	to consume; to spend
消失	xiāo shī	氵	to disappear; to fade away
消息	xiāo xi	氵	news; information
效果	xiào guǒ	攵	result; effect; efficacy
写作	xiě zuò	冖	to write; to compose; writing
心	xīn	心	heart; mind; intention
信封	xìn fēng	亻	envelope
信任	xìn rèn	亻	to trust; to have confidence in
行李	xíng li	行	luggage
形成	xíng chéng	彡	to form; to take shape
形式	xíng shì	彡	outer appearance; form; shape
形象	xíng xiàng	彡	image; form; figure
形状	xíng zhuàng	彡	form; shape
幸福	xìng fú	干	happiness; happy; blessed
幸运	xìng yùn	干	fortunate; lucky; fortune
性	xìng	忄	nature; character; property
性别	xìng bié	忄	gender; sex
性格	xìng gé	忄	nature; disposition; temperament
修	xiū	亻	to decorate; to embellish; to repair
修改	xiū gǎi	亻	to amend; to alter; to modify
需求	xū qiú	雨	requirement; to require; (economics) demand
需要	xū yào	雨	to need; to want; to demand; to require; needs
宣布	xuān bù	宀	to declare; to announce; to proclaim
宣传	xuān chuán	宀	to disseminate; to give publicity to; propaganda
选手	xuǎn shǒu	辶	athlete; contestant
学费	xué fèi	子	tuition fee; tuition
血	xuè	血	blood; colloquial pr. [xiě]
训练	xùn liàn	讠	to train; to drill; training
压	yā	厂	to press; to push down; to keep under (control)
压力	yā lì	厂	pressure
烟	yān	火	cigarette or pipe tobacco; smoke; mist
眼前	yǎn qián	目	before one's eyes; now; at present
演	yǎn	氵	to develop; to evolve; to practice
演唱	yǎn chàng	氵	sung performance; to sing for an audience
演唱会	yǎn chàng huì	氵	vocal recital or concert
演出	yǎn chū	氵	to act (in a play); to perform; to put on (a performance)
演员	yǎn yuán	氵	actor or actress; performer
羊	yáng	羊	sheep; goat
阳光	yáng guāng	阝	sunshine; (of personality) upbeat; energetic; transparent (open to public scrutiny)
要是	yào shi	覀	(coll.) if
一方面	yī fāng miàn	一	on the one hand
一切	yī qiè	一	everything; every; all
衣架	yī jià	衣	clothes hanger; clothes rack
已	yǐ	己	already; to stop; then
以来	yǐ lái	人	since (a previous event)
艺术	yì shù	艹	art
意外	yì wài	心	unexpected; accident; mishap
意义	yì yì	心	sense; meaning; significance
因此	yīn cǐ	囗	thus; consequently; as a result
银	yín	钅	silver; silver-colored; relating to money or currency
银牌	yín pái	钅	silver medal
印象	yìn xiàng	卩	impression (sth that stays in one's mind); a memory
应当	yīng dāng	广	should; ought to
应用	yìng yòng	广	to put to use; to apply; practical
迎接	yíng jiē	辶	to welcome; to greet
营养	yíng yǎng	艹	nutrition; nourishment
赢	yíng	贝	to beat; to win; to profit
影视	yǐng shì	彡	movies and television
优点	yōu diǎn	亻	merit; benefit; strong point
优势	yōu shì	亻	superiority; dominance; advantage
由	yóu	田	to follow; from; because of; due to
由于	yóu yú	田	due to; as a result of; thanks to
邮件	yóu jiàn	阝	mail; post; email
邮票	yóu piào	阝	(postage) stamp
邮箱	yóu xiāng	阝	mailbox; post office box; email
游	yóu	氵	to swim; variant of 游
游戏	yóu xì	氵	game; to play
游泳	yóu yǒng	氵	swimming; to swim
有的是	yǒu de shì	月	have plenty of; there's no lack of
有利	yǒu lì	月	advantageous; favorable
有效	yǒu xiào	月	effective; in effect; valid
预报	yù bào	页	forecast
预防	yù fáng	页	to prevent; to take precautions against; to protect
预计	yù jì	页	to forecast; to predict; to estimate
预习	yù xí	页	to prepare a lesson
员	yuán	口	person; employee; member
员工	yuán gōng	口	staff; personnel; employee
愿望	yuàn wàng	心	desire; wish
约	yāo	纟	to weigh in a balance or on a scale
运输	yùn shū	辶	to transport; to carry; transportation
杂志	zá zhì	木	magazine
早已	zǎo yǐ	日	for a long time; long since; (dialect) in the past
造	zào	辶	to make; to build; to manufacture
造成	zào chéng	辶	to bring about; to create; to cause
责任	zé rèn	贝	responsibility; blame; duty
增加	zēng jiā	土	to raise; to increase
增长	zēng zhǎng	土	to grow; to increase
展开	zhǎn kāi	尸	to unfold; to spread out; to open up; to launch; to carry out
张	zhāng	弓	to open up; to spread; sheet of paper
长城	Cháng chéng	长	the Great Wall
长处	cháng chù	长	good aspects; strong points
长期	cháng qī	长	long term; long time; long range (of a forecast)
照	zhào	灬	variant of 照; to shine; to illuminate
者	zhě	耂	(after a verb or adjective) one who (is) ...; (after a noun) person involved in ...; -er
真实	zhēn shí	目	true; real
争	zhēng	亅	to strive for; to vie for; to argue or debate
争取	zhēng qǔ	亅	to fight for; to strive for; to win over
整	zhěng	攵	exactly; in good order; whole
整个	zhěng gè	攵	whole; entire; total
整理	zhěng lǐ	攵	to arrange; to tidy up; to sort out
整齐	zhěng qí	攵	orderly; neat; even
整体	zhěng tǐ	攵	whole entity; entire body; synthesis
整天	zhěng tiān	攵	all day long; whole day
整整	zhěng zhěng	攵	whole; full
正式	zhèng shì	止	formal; official
证	zhèng	讠	to admonish; variant of 证
证件	zhèng jiàn	讠	certificate; papers; credentials; document; ID
证据	zhèng jù	讠	evidence; proof; testimony
证明	zhèng míng	讠	proof; certificate; identification
支	zhī	支	to support; to sustain; to erect
支持	zhī chí	支	to be in favor of; to support; to back
支付	zhī fù	支	to pay (money)
直	zhí	目	straight; to straighten; fair and reasonable
直播	zhí bō	目	(TV, radio) to broadcast live; live broadcast; (Internet) to livestream
直到	zhí dào	目	until
值	zhí	亻	value; (to be) worth; to happen to
值得	zhí de	亻	to be worth; to deserve
职工	zhí gōng	耳	workers; staff
职业	zhí yè	耳	occupation; profession; vocation; professional
只好	zhǐ hǎo	口	to have no other option but to ...; to have to; to be forced to
只是	zhǐ shì	口	merely; only; just; nothing but; simply; but; however
只有	zhǐ yǒu	口	only have ...; there is only ...; (used in combination with 才) it is only if one ... (that one can ...) (Example: 只有通过治疗才能痊愈 "the only way to cure it is with therapy")
指	zhǐ	扌	finger; to point at or to; to indicate or refer to
指出	zhǐ chū	扌	to indicate; to point out
指导	zhǐ dǎo	扌	to guide; to give directions; to direct
至今	zhì jīn	至	so far; to this day; until now
至少	zhì shǎo	至	at least; (to say the) least
志愿	zhì yuàn	心	aspiration; ambition; to volunteer
志愿者	zhì yuàn zhě	心	volunteer
制定	zhì dìng	刂	to draw up; to formulate
制度	zhì dù	刂	system (e.g. political, adminstrative etc); institution
制造	zhì zào	刂	to manufacture; to make
制作	zhì zuò	刂	to make; to manufacture
中部	zhōng bù	丨	middle part; central section
中华民族	Zhōng huá mín zú	丨	the Chinese nation; the Chinese people (collective reference to all the ethnic groups in China)
终于	zhōng yú	纟	at last; in the end; finally
钟	zhōng	钅	handleless cup; goblet; to concentrate
种	zhǒng	禾	seed; species; kind
种子	zhǒng zi	禾	seed
重大	zhòng dà	里	great; important; major
周围	zhōu wéi	口	environs; surroundings; periphery
猪	zhū	犭	hog; pig; swine
主持	zhǔ chí	丶	to take charge of; to manage or direct; to preside over
主动	zhǔ dòng	丶	to take the initiative; to do sth of one's own accord; spontaneous
主任	zhǔ rèn	丶	director; head
主意	zhǔ yi	丶	plan; idea; decision
主张	zhǔ zhāng	丶	to advocate; to stand for; view
注意	zhù yì	氵	to take note of; to pay attention to
祝	zhù	礻	to pray for; to wish (sb bon voyage, happy birthday etc); person who invokes the spirits during sacrificial ceremonies
抓	zhuā	扌	to grab; to catch; to arrest
抓住	zhuā zhù	扌	to grab hold of; to capture
专家	zhuān jiā	一	expert; specialist
专门	zhuān mén	一	specialist; specialized; customized
专题	zhuān tí	一	specific topic (addressed by a book, lecture, TV program etc); article, report or program etc on a specific topic
专业	zhuān yè	一	specialty; specialized field; main field of study (at university)
转	zhuǎi	车	see 转文
转变	zhuǎn biàn	车	to change; to transform; shift
状况	zhuàng kuàng	犬	condition; state; situation
状态	zhuàng tài	犬	condition; state; state of affairs
追	duī	辶	to sculpt; to carve; musical instrument (old)
准	zhǔn	冫	to allow; to grant; in accordance with
资格	zī gé	贝	qualifications; seniority
资金	zī jīn	贝	funds; capital
自从	zì cóng	自	since (a time); ever since
自动	zì dòng	自	automatic; voluntarily
自觉	zì jué	自	conscious; aware; on one's own initiative
自然	zì rán	自	nature; natural; naturally
自身	zì shēn	自	itself; oneself; one's own
自主	zì zhǔ	自	independent; to act for oneself; autonomous
子女	zǐ nǚ	子	children; sons and daughters
总	zǒng	心	general; overall; to sum up; in every case; always; invariably
总结	zǒng jié	心	to sum up; to conclude; summary
总是	zǒng shì	心	always
足够	zú gòu	足	enough; sufficient
足球	zú qiú	足	soccer ball; a football; soccer
组合	zǔ hé	纟	to assemble; to combine; to compose
左右	zuǒ yòu	工	left and right; nearby; approximately
作品	zuò pǐn	亻	work (of art); opus
作者	zuò zhě	亻	author; writer
做客	zuò kè	亻	to be a guest or visitor
''';

const hsk4Str = '''
阿姨	ā yí	阝	maternal aunt; step-mother; childcare worker
矮	ǎi	矢	low; short (in length)
矮小	ǎi xiǎo	矢	short and small; low and small; undersized
爱国	ài guó	爫	to love one's country; patriotic
爱护	ài hù	爫	to cherish; to treasure; to take care of
安	ān	宀	(bound form) calm; peaceful; to calm; to set at ease; safe; secure; in good health
安置	ān zhì	宀	to find a place for; to help settle down; to arrange for
按时	àn shí	扌	on time; before deadline; on schedule
暗	àn	日	variant of 暗
暗示	àn shì	日	to hint; to suggest; hint; suggestion
巴士	bā shì	巳	bus (loanword); motor coach
百货	bǎi huò	白	general merchandise
摆	bǎi	扌	to arrange; to exhibit; to move to and fro
摆动	bǎi dòng	扌	to sway; to swing; to move back and forth
摆脱	bǎi tuō	扌	to break away from; to cast off (old ideas etc); to get rid of
败	bài	贝	to defeat; to damage; to lose (to an opponent)
办事	bàn shì	力	to handle (affairs); to work
包裹	bāo guǒ	勹	to wrap up; to bind up; bundle
包含	bāo hán	勹	to contain; to embody; to include
包括	bāo kuò	勹	to comprise; to include; to involve
薄	báo	艹	thin; cold in manner; indifferent
宝	bǎo	宀	variant of 宝
宝宝	bǎo bao	宀	darling; baby
宝贝	bǎo bèi	宀	treasured object; treasure; darling
宝贵	bǎo guì	宀	valuable; precious; to value
宝石	bǎo shí	宀	precious stone; gem
保密	bǎo mì	亻	to keep sth confidential; to maintain secrecy
保守	bǎo shǒu	亻	conservative; to guard; to keep
抱	bào	扌	to hold; to carry (in one's arms); to hug
背景	bèi jǐng	⺼	background; backdrop; context; (fig.) powerful backer
倍	bèi	亻	(two, three etc) -fold; times (multiplier); double
被迫	bèi pò	衤	to be compelled; to be forced
本科	běn kē	木	undergraduate course; undergraduate (attributive)
笨	bèn	⺮	stupid; foolish; silly
比分	bǐ fēn	比	score
毕业	bì yè	比	graduation; to graduate; to finish school
毕业生	bì yè shēng	比	graduate
避	bì	辶	to avoid; to shun; to flee
避免	bì miǎn	辶	to avert; to prevent; to avoid
编	biān	纟	to weave; to plait; to organize
辩论	biàn lùn	辛	debate; argument; to argue over
标志	biāo zhì	木	sign; mark; symbol
表情	biǎo qíng	衣	(facial) expression; to express one's feelings
表扬	biǎo yáng	衣	to praise; to commend
冰	bīng	冫	ice; to chill sth; (of an object or substance) to feel cold
冰箱	bīng xiāng	冫	icebox; freezer cabinet; refrigerator
冰雪	bīng xuě	冫	ice and snow
兵	bīng	八	soldiers; a force; an army
不管	bù guǎn	一	not to be concerned; regardless of; no matter
不然	bù rán	一	not so; no; or else
不要紧	bù yào jǐn	一	unimportant; not serious; it doesn't matter
不在乎	bù zài hu	一	not to care
布置	bù zhì	巾	to put in order; to arrange; to decorate
步行	bù xíng	止	to go on foot; to walk
擦	cā	扌	to rub; to scratch; to towel; to wipe with a towel; to apply (lipstick, lotion etc)
材料	cái liào	木	(raw) material; data; (fig.) person who has the potential to do the job
财产	cái chǎn	贝	property; assets; estate
财富	cái fù	贝	wealth; riches
采访	cǎi fǎng	釆	to interview; to gather news; to hunt for and collect
参考	cān kǎo	厶	consultation; reference; to consult
参与	cān yù	厶	to participate (in sth)
操场	cāo chǎng	扌	playground; sports field; drill ground
操作	cāo zuò	扌	to work; to operate; to manipulate
测	cè	氵	to survey; to measure; to conjecture
测量	cè liáng	氵	survey; to measure; to gauge
测试	cè shì	氵	to test (machinery etc); to test (a person's skill in a particular area); a test
曾	céng	曰	once; already; ever (in the past)
茶叶	chá yè	艹	tea; tea leaves
产品	chǎn pǐn	亠	goods; merchandise; product
常识	cháng shí	巾	common sense; general knowledge
唱片	chàng piàn	口	gramophone record; LP; music CD
抄	chāo	扌	to make a copy; to plagiarize; to search and seize
抄写	chāo xiě	扌	to copy; to transcribe
潮	cháo	氵	tide; damp; moist; humid; fashionable; trendy
潮流	cháo liú	氵	tide; current; trend
潮湿	cháo shī	氵	damp; moist
彻底	chè dǐ	彳	thorough; thoroughly; complete
沉	chén	氵	to submerge; to immerse; to sink
沉默	chén mò	氵	taciturn; uncommunicative; silent
沉重	chén zhòng	氵	heavy; hard; serious
称赞	chēng zàn	禾	to praise; to acclaim; to commend
成人	chéng rén	戈	adult
承担	chéng dān	手	to undertake; to assume (responsibility etc)
承认	chéng rèn	手	to admit; to concede; to recognize
承受	chéng shòu	手	to bear; to support; to inherit
诚实	chéng shí	讠	honest
诚信	chéng xìn	讠	genuine; honest; in good faith
程序	chéng xù	禾	procedures; sequence; order
吃惊	chī jīng	口	to be startled; to be shocked; to be amazed
迟到	chí dào	辶	to arrive late
尺	chě	尸	one of the characters used to represent a musical note in gongche notation, 工尺谱
尺寸	chǐ cun	尸	size; dimensions; measurements (esp. of clothes); (coll.) propriety
尺子	chǐ zi	尸	ruler (measuring instrument)
充电	chōng diàn	儿	to recharge (a battery); (fig.) to recharge one's batteries (through leisure); to update one's skills and knowledge
充电器	chōng diàn qì	儿	battery charger
充分	chōng fèn	儿	ample; sufficient; adequate
冲	chōng	冫	(of water) to dash against; to mix with water; to infuse
虫子	chóng zi	虫	insect; bug; worm
抽	chōu	扌	to draw out; to pull out from in between; to remove part of the whole
抽奖	chōu jiǎng	扌	to draw a prize; a lottery; a raffle
抽烟	chōu yān	扌	to smoke (a cigarette, tobacco)
出色	chū sè	凵	remarkable; outstanding
出售	chū shòu	凵	to sell; to offer for sale; to put on the market
出席	chū xí	凵	to attend; to participate; present
处	chǔ	夂	to reside; to live; to dwell
处于	chǔ yú	夂	to be in (some state, position, or condition)
穿上	chuān shang	穴	to put on (clothes etc)
传统	chuán tǒng	亻	tradition; traditional; convention
窗户	chuāng hu	穴	window
窗台	chuāng tái	穴	window sill; window ledge
窗子	chuāng zi	穴	window
春季	chūn jì	日	springtime
纯	chún	纟	pure; simple; unmixed
纯净水	chún jìng shuǐ	纟	purified water
词汇	cí huì	讠	variant of 词汇
此	cǐ	止	this; these
此外	cǐ wài	止	besides; in addition; moreover
刺	cī	刂	(onom.) whoosh
刺激	cì jī	刂	to provoke; to irritate; to upset; to stimulate; to excite; irritant
从此	cóng cǐ	人	from now on; since then; henceforth
粗	cū	米	coarse; rough; thick (for cylindrical objects)
粗心	cū xīn	米	careless; thoughtless
促进	cù jìn	亻	to promote (an idea or cause); to advance; boost
促使	cù shǐ	亻	to induce; to promote; to urge
促销	cù xiāo	亻	to promote sales
措施	cuò shī	扌	measure; step
答案	dá àn	⺮	answer; solution
打败	dǎ bài	扌	to defeat; to overpower; to beat
打雷	dǎ léi	扌	to rumble with thunder; clap of thunder
打扫	dǎ sǎo	扌	to clean; to sweep
打折	dǎ zhé	扌	to give a discount
打针	dǎ zhēn	扌	to give or have an injection
大巴	dà bā	大	(coll.) large bus; coach; (abbr. for 大型巴士)
大多	dà duō	大	for the most part; many; most
大方	dà fāng	大	expert; scholar; mother earth
大哥	dà gē	大	eldest brother; big brother (polite address for a man of about the same age as oneself); gang leader
大规模	dà guī mó	大	large scale; extensive; wide scale
大会	dà huì	大	general assembly; general meeting; convention
大姐	dà jiě	大	big sister; elder sister; older sister (also polite term of address for a girl or woman slightly older than the speaker)
大楼	dà lóu	大	building (a relatively large, multistory one)
大陆	dà lù	大	continent; mainland
大妈	dà mā	大	father's elder brother's wife; aunt (affectionate term for an elderly woman)
大型	dà xíng	大	large; large-scale
大爷	dà yé	大	arrogant idler; self-centered show-off
大众	dà zhòng	大	the masses; the great bulk of the population; popular (of music, science etc)
代替	dài tì	亻	to replace; to take the place of
待遇	dài yù	彳	treatment; pay; salary
袋	dài	衣	pouch; bag; sack
戴	dài	戈	to put on or wear (glasses, hat, gloves etc); to respect; to bear
单	dān	丷	bill; list; form
单纯	dān chún	丷	simple; pure; unsophisticated
单调	dān diào	丷	monotonous
单独	dān dú	丷	alone; by oneself; on one's own
担保	dān bǎo	扌	to guarantee; to vouch for
担任	dān rèn	扌	to hold a governmental office or post; to assume office of; to take charge of
担心	dān xīn	扌	anxious; worried; uneasy
淡	dàn	氵	insipid; diluted; weak
导游	dǎo yóu	寸	tour guide; guidebook; to conduct a tour
导致	dǎo zhì	寸	to lead to; to create; to cause
倒闭	dǎo bì	亻	to go bankrupt; to close down
倒车	dǎo chē	亻	to change buses, trains etc
地面	dì miàn	土	floor; ground; surface
地位	dì wèi	土	position; status; place
地下	dì xià	土	underground; subterranean; covert
地址	dì zhǐ	土	address
的确	dí què	白	really; indeed
得意	dé yì	彳	proud of oneself; pleased with oneself; complacent
灯光	dēng guāng	火	(stage) lighting; light
登	dēng	癶	to scale (a height); to ascend; to mount
登记	dēng jì	癶	to register (one's name)
登录	dēng lù	癶	to register; to log in
登山	dēng shān	癶	to climb a mountain; climbing; mountaineering
敌人	dí rén	舌	enemy
底	de	广	(equivalent to 的 as possessive particle)
典型	diǎn xíng	八	model; typical case; archetype
点名	diǎn míng	灬	roll call; to mention sb by name; (to call or praise or criticize sb) by name
电灯	diàn dēng	曰	electric light
电动车	diàndòngchē	曰	Electric vehicle
电梯	diàn tī	曰	elevator; escalator
电源	diàn yuán	曰	electric power source
调皮	tiáo pí	讠	naughty; mischievous; unruly
顶	dǐng	页	apex; crown of the head; top
定	dìng	宀	to set; to fix; to determine
冬季	dōng jì	⺀	winter
动画片	dòng huà piàn	力	animated film
动摇	dòng yáo	力	to sway; to waver; to rock
豆腐	dòu fu	豆	tofu; bean curd
独立	dú lì	犭	independent; independence; to stand alone
独特	dú tè	犭	unique; distinctive
独自	dú zì	犭	alone
堵	dǔ	土	to block up (a road, pipe etc); to stop up (a hole); (fig.) (of a person) choked up with anxiety or stress
堵车	dǔ chē	土	traffic jam; (of traffic) to get congested
肚子	dù zi	⺼	belly; abdomen; stomach
度过	dù guò	广	to pass; to spend (time); to survive
锻炼	duàn liàn	钅	to toughen; to temper; to engage in physical exercise
对比	duì bǐ	寸	to contrast; contrast; ratio
对付	duì fu	寸	to handle; to deal with; to tackle; to get by with; to make do; (dialect) (usu. used in the negative) to get along with (sb)
对于	duì yú	寸	regarding; as far as (sth) is concerned; with regard to
多次	duō cì	夕	many times; repeatedly
多年	duō nián	夕	many years; for many years; longstanding
多样	duō yàng	夕	diverse; diversity; manifold
多种	duō zhǒng	夕	many kinds of; multiple; diverse; multi-
恶心	ě xīn	心	variant of 恶心
儿童	ér tóng	儿	child
而	ér	而	and; as well as; and so
而是	ér shì	而	rather
耳机	ěr jī	耳	headphones; earphones; telephone receiver
二手	èr shǒu	二	indirectly acquired; second-hand (information, equipment etc); assistant
发挥	fā huī	又	to display; to exhibit; to bring out implicit or innate qualities
发票	fā piào	又	invoice; receipt or bill for purchase
发烧	fā shāo	又	to have a high temperature (from illness); to have a fever
法	fǎ	氵	variant of 法
法官	fǎ guān	氵	judge (in court)
法律	fǎ lǜ	氵	law
法院	fǎ yuàn	氵	court of law; court
翻	fān	羽	to turn over; to flip over; to overturn
翻译	fān yì	羽	to translate; to interpret; translator
烦	fán	火	to feel vexed; to bother; to trouble
反	fǎn	又	contrary; in reverse; inside out or upside down
反而	fǎn ér	又	on the contrary; instead
反映	fǎn yìng	又	to mirror; to reflect; mirror image
方	fāng	方	square; power or involution (math.); upright
方案	fāng àn	方	plan; program (for action etc); proposal
方针	fāng zhēn	方	policy; guidelines
放松	fàng sōng	攵	to relax; to slacken; to loosen
非	fēi	非	to not be; not; wrong; incorrect; non-; un-; in-; de-
肥	féi	⺼	fat; fertile; loose-fitting or large
分布	fēn bù	刀	to scatter; to distribute; to be distributed (over an area etc)
分散	fēn sàn	刀	to scatter; to disperse; to distribute
分手	fēn shǒu	刀	to part company; to split up; to break up
分为	fēn wéi	刀	to divide sth into (parts); to subdivide
分之	fēn zhī	刀	(indicating a fraction)
纷纷	fēn fēn	纟	one after another; in succession; one by one
奋斗	fèn dòu	大	to strive; to struggle
风格	fēng gé	风	style
风景	fēng jǐng	风	scenery; landscape
风俗	fēng sú	风	social custom
封闭	fēng bì	寸	to close; to seal off; to close down (an illegal venue); closed (i.e. isolated from outside input)
否则	fǒu zé	口	otherwise; if not; or (else)
符号	fú hào	⺮	symbol; mark; sign
符合	fú hé	⺮	in keeping with; in accordance with; tallying with
付出	fù chū	亻	to pay; to expend; to invest (energy or time)
负担	fù dān	贝	to bear (an expense, a responsibility etc); burden
附近	fù jìn	阝	nearby; neighboring; (in the) vicinity (of); neighborhood
复制	fù zhì	夊	to duplicate; to make a copy of; to copy
夫妇	fū fù	大	a (married) couple; husband and wife
夫妻	fū qī	大	husband and wife; married couple
夫人	fū ren	大	lady; madam; Mrs.
改善	gǎi shàn	攵	to make better; to improve
改正	gǎi zhèng	攵	to correct; to amend; to put right
盖	gài	皿	lid; top; cover
概括	gài kuò	木	to summarize; to generalize; briefly; in broad outline
感兴趣	gǎn xìng qù	心	to be interested
高潮	gāo cháo	高	high tide; high water; upsurge; peak of activity; climax (of a story, a competition etc)
高价	gāo jià	高	high price
高尚	gāo shàng	高	noble; lofty; refined
高铁	gāo tiě	高	high speed rail
格外	gé wài	木	especially; particularly
隔	gé	阝	to separate; to partition; to stand or lie between
隔开	gé kāi	阝	to separate
个别	gè bié	丨	individually; one by one; just one or two; exceptional; rare
个体	gè tǐ	丨	individual
各个	gè gè	口	every; various; separately, one by one
根	gēn	木	root; basis; classifier for long slender objects, e.g. cigarettes, guitar strings
根据	gēn jù	木	according to; based on; basis
工程	gōng chéng	工	engineering; an engineering project; project
公元	gōng yuán	八	CE (Common Era); Christian Era; AD (Anno Domini)
供应	gōng yìng	亻	to supply; to provide; to offer
共	gòng	八	common; general; to share
构成	gòu chéng	木	to constitute; to form; to compose
构造	gòu zào	木	structure; composition; tectonic (geology)
购买	gòu mǎi	贝	to purchase; to buy
购物	gòu wù	贝	shopping
骨头	gǔ tou	骨	bone; moral character; bitterness
固定	gù dìng	囗	to fix; to fasten; to set rigidly in place
瓜	guā	瓜	melon; gourd; squash
怪	guài	忄	bewildering; odd; strange
关闭	guān bì	丷	to close; to shut (a window etc); (of a shop, school etc) to shut down
关于	guān yú	丷	pertaining to; concerning; with regard to
官	guān	宀	government official; governmental; official
官方	guān fāng	宀	government; official (approved or issued by an authority)
光临	guāng lín	儿	(formal) to honor with one's presence; to attend
光盘	guāng pán	儿	compact disc (CD); DVD; CD-ROM
逛	guàng	辶	to stroll; to visit
归	guī	彐	to return; to go back to; to give back to
规律	guī lǜ	见	rule (e.g. of science); law of behavior; regular pattern
规模	guī mó	见	scale; scope; extent
规则	guī zé	见	rule; regulation; rules and regulations
果实	guǒ shí	木	fruit (produced by a plant); (fig.) fruits (of success etc); results
过分	guò fèn	辶	excessive; undue; overly
海水	hǎi shuǐ	氵	seawater
海鲜	hǎi xiān	氵	seafood
含	hán	口	to keep in the mouth; to contain
含量	hán liàng	口	content; quantity contained
含义	hán yì	口	meaning (implicit in a phrase); implied meaning; hidden meaning
含有	hán yǒu	口	to contain; including
寒假	hán jià	宀	winter vacation
寒冷	hán lěng	宀	cold (climate); frigid; very cold
航班	háng bān	舟	(scheduled) flight; (scheduled) sailing
航空	háng kōng	舟	aviation
毫米	háo mǐ	毛	millimeter
毫升	háo shēng	毛	milliliter
好友	hǎo yǒu	女	close friend; pal; (social networking website) friend
号码	hào mǎ	口	number
合同	hé tong	口	(business) contract
黑暗	hēi àn	黑	dark; darkly; darkness
红包	hóng bāo	纟	money wrapped in red as a gift; bonus payment; kickback
后头	hòu tou	口	behind; the back; the rear
厚	hòu	厂	thick; deep or profound; kind
呼吸	hū xī	口	to breathe
忽视	hū shì	心	to neglect; to overlook; to disregard; to ignore
户	hù	户	a household; door; family
护士	hù shi	扌	nurse
划	huá	刂	to row; to paddle; profitable
怀念	huái niàn	忄	to cherish the memory of; to think of; to reminisce
怀疑	huái yí	忄	to doubt (sth); to be skeptical of; to have one's doubts
缓解	huǎn jiě	纟	to bring relief; to alleviate (a crisis); to dull (a pain)
黄瓜	huáng guā	黄	cucumber
黄金	huáng jīn	黄	gold; golden (opportunity); prime (time)
回复	huí fù	囗	to reply; to recover; to return (to a previous condition)
汇	huì	氵	to remit; to converge (of rivers); to exchange
汇报	huì bào	氵	to report; to give an account of; to collect information and report back
汇率	huì lǜ	氵	exchange rate
会计	kuài jì	人	accountant; accountancy; accounting
婚礼	hūn lǐ	女	wedding ceremony; wedding
伙	huǒ	亻	meals (abbr. for 食); variant of 伙
伙伴	huǒ bàn	亻	partner; companion; comrade
或许	huò xǔ	戈	perhaps; maybe
货	huò	贝	goods; money; commodity
获	huò	艹	(literary) to catch; to capture; (literary) to get; to obtain; to win
获得	huò dé	艹	to obtain; to receive; to get
获奖	huò jiǎng	艹	to win an award
获取	huò qǔ	艹	to gain; to get; to acquire
机构	jī gòu	木	mechanism; structure; organization
机遇	jī yù	木	opportunity; favorable circumstance; stroke of luck
积累	jī lěi	禾	to accumulate; accumulation; cumulative
激动	jī dòng	氵	to move emotionally; to stir up (emotions); to excite
激烈	jī liè	氵	(of competition or fighting) intense; fierce; (of pain) acute
及格	jí gé	又	to pass an exam or a test; to meet a minimum standard
即将	jí jiāng	卩	on the eve of; to be about to; to be on the verge of
极	jí	木	extremely; pole (geography, physics); utmost
极其	jí qí	木	extremely
急忙	jí máng	心	hastily
集合	jí hé	隹	to gather; to assemble; (math.) set
几乎	jī hū	几	almost; nearly; practically
记载	jì zǎi	讠	to write down; to record; written account
纪律	jì lǜ	纟	discipline
技巧	jì qiǎo	扌	skill; technique
季	jì	子	season; the last month of a season; fourth or youngest amongst brothers
季度	jì dù	子	quarter of a year; season (sports)
季节	jì jié	子	time; season; period
既	jì	旡	already; since; both... (and...)
既然	jì rán	旡	since; as; this being the case
寄	jì	宀	to send; to mail; to entrust
加班	jiā bān	力	to work overtime
加入	jiā rù	力	to become a member; to join; to mix into
加油站	jiā yóu zhàn	力	gas station
家务	jiā wù	宀	household duties; housework
假如	jiǎ rú	亻	if
坚固	jiān gù	土	firm; firmly; hard
减	jiǎn	冫	to lower; to decrease; to reduce
减肥	jiǎn féi	冫	to lose weight
减少	jiǎn shǎo	冫	to lessen; to decrease; to reduce; to lower
检测	jiǎn cè	木	to detect; to test; detection
简历	jiǎn lì	⺮	curriculum vitae (CV); résumé; biographical notes
健身	jiàn shēn	亻	to exercise; to keep fit; to work out
渐渐	jiàn jiàn	氵	gradually
江	jiāng	氵	river
讲究	jiǎng jiu	讠	to pay particular attention to; carefully selected for quality; tastefully chosen
讲座	jiǎng zuò	讠	a course of lectures
奖	jiǎng	大	prize; award; encouragement
奖金	jiǎng jīn	大	premium; award money; bonus
奖学金	jiǎng xué jīn	大	scholarship
降	jiàng	阝	to drop; to fall; to come down
降低	jiàng dī	阝	to reduce; to lower; to bring down
降价	jiàng jià	阝	to cut the price; to drive down the price; to get cheaper
降落	jiàng luò	阝	to descend; to land
降温	jiàng wēn	阝	to become cooler; to lower the temperature; cooling
交换	jiāo huàn	亠	to exchange; to swap; to switch (telecom)
交际	jiāo jì	亠	communication; social intercourse
角色	jué sè	角	role; character in a novel; persona
教授	jiào shòu	攵	professor; to instruct; to lecture on
教训	jiào xun	攵	to provide guidance; to lecture sb; to upbraid
阶段	jiē duàn	阝	stage; section; phase
街道	jiē dào	行	street; subdistrict; residential district
节省	jié shěng	艹	saving; to save; to use sparingly
结	jiē	纟	(of a plant) to produce (fruit or seeds); Taiwan pr. [jié]
结构	jié gòu	纟	structure; composition; makeup
结论	jié lùn	纟	conclusion; verdict; to conclude
解释	jiě shì	角	explanation; to explain; to interpret
姐妹	jiě mèi	女	sisters; siblings; sister (school, city etc)
尽快	jǐn kuài	尸	as quickly as possible; as soon as possible
尽力	jìn lì	尸	to strive one's hardest; to spare no effort
紧密	jǐn mì	糸	inseparably close
近代	jìn dài	辶	the not-very-distant past; modern times, excluding recent decades; (in the context of Chinese history) the period from the Opium Wars until the May 4th Movement (mid-19th century to 1919)
进口	jìn kǒu	辶	to import; imported; entrance
禁止	jìn zhǐ	示	to prohibit; to forbid; to ban
经典	jīng diǎn	纟	the classics; scriptures; classical
精力	jīng lì	米	energy
竟然	jìng rán	立	unexpectedly; to one's surprise; in spite of everything
镜头	jìng tóu	钅	camera lens; camera shot (in a movie etc); scene
镜子	jìng zi	钅	mirror
究竟	jiū jìng	穴	to go to the bottom of a matter; after all; when all is said and done
酒吧	jiǔ bā	酉	bar; pub; saloon
居民	jū mín	户	resident; inhabitant
居住	jū zhù	户	to reside; to dwell; to live in a place
局	jú	尸	narrow
巨大	jù dà	匚	huge; immense; very large
具备	jù bèi	八	to possess; to have; equipped with
距离	jù lí	足	distance; to be apart from
聚	jù	耳	to congregate; to assemble; to mass
聚会	jù huì	耳	party; gathering; to meet
卷	juǎn	㔾	to roll up; roll; classifier for small rolled things (wad of paper money, movie reel etc)
开花	kāi huā	廾	to bloom; to blossom; to flower; (fig.) to burst; to split open; (fig.) to burst with joy
开水	kāi shuǐ	廾	boiled water; boiling water
看不起	kàn bu qǐ	目	to look down upon; to despise
看来	kàn lai	目	apparently; it seems that
看望	kàn wàng	目	to pay a visit to; to see (sb)
考察	kǎo chá	耂	to inspect; to observe and study; on-the-spot investigation
考虑	kǎo lǜ	耂	to think over; to consider; consideration
棵	kē	木	classifier for trees, cabbages, plants etc
可见	kě jiàn	口	it can clearly be seen (that this is the case); it is (thus) clear; clear
空间	kōng jiān	穴	space; room; (fig.) scope; leeway; (astronomy) outer space
口袋	kǒu dài	口	pocket; bag; sack
口语	kǒu yǔ	口	colloquial speech; spoken language; vernacular language
苦	kǔ	艹	bitter; hardship; pain
快递	kuài dì	忄	express delivery
宽	kuān	宀	wide; broad; loose
宽广	kuān guǎng	宀	wide; broad; extensive
矿泉水	kuàng quán shuǐ	石	mineral water
扩大	kuò dà	扌	to expand; to enlarge; to broaden one's scope
扩展	kuò zhǎn	扌	to extend; to expand; extension
括号	kuò hào	扌	parentheses; brackets
垃圾	lā jī	土	trash; refuse; garbage
拉开	lā kāi	扌	to pull open; to pull apart; to space out
辣	là	辛	old variant of 辣
来不及	lái bu jí	木	there's not enough time (to do sth); it's too late (to do sth)
来得及	lái de jí	木	to have enough time; can do it in time; can still make it
来源	lái yuán	木	source (of information etc); origin
老公	lǎo gōng	老	(coll.) husband
老家	lǎo jiā	老	native place; place of origin; home state or region
老婆	lǎo pó	老	(coll.) wife
老实	lǎo shi	老	honest; sincere; well-behaved; naive; gullible
乐趣	lè qù	丿	delight; pleasure; joy
了不起	liǎo bu qǐ	亅	amazing; terrific; extraordinary
了解	liǎo jiě	亅	to understand; to realize; to find out
泪	lèi	氵	tears
泪水	lèi shuǐ	氵	teardrop; tears
类型	lèi xíng	大	type; kind; category; (computer programming) type
冷静	lěng jìng	冫	calm; cool-headed; dispassionate; (of a place) deserted; quiet
厘米	lí mǐ	厂	centimeter
离不开	lí bu kāi	禸	inseparable; inevitably linked to
力气	lì qi	力	strength
历史	lì shǐ	厂	history
立即	lì jí	立	immediately
利息	lì xī	刂	interest (on a loan)
利益	lì yì	刂	benefit; (in sb's) interest
俩	liǎ	亻	two (colloquial equivalent of 两个); both; some
良好	liáng hǎo	艮	good; favorable; well
粮食	liáng shi	米	foodstuff; cereals
两边	liǎng bian	一	either side; both sides
量	liáng	里	to measure
疗养	liáo yǎng	疒	to get well; to heal; to recuperate
列	liè	刂	to arrange; to line up; file
列车	liè chē	刂	(railway) train
列入	liè rù	刂	to include on a list
列为	liè wéi	刂	to be classified as
临时	lín shí	丨	as the time draws near; at the last moment; temporary
零食	líng shí	雨	between-meal nibbles; snacks
流传	liú chuán	氵	to spread; to circulate; to hand down
楼梯	lóu tī	木	stair; staircase
陆地	lù dì	阝	dry land (as opposed to the sea)
陆续	lù xù	阝	in turn; successively; one after the other
录取	lù qǔ	彐	to accept an applicant (prospective student, employee etc) who passes an entrance exam; to admit (a student); to hire (a job candidate)
律师	lǜ shī	彳	lawyer
率先	shuài xiān	玄	to take the lead; to show initiative
轮	lún	车	wheel; disk; ring; steamship; to take turns; to rotate
轮船	lún chuán	车	steamship; steamer; steamboat
轮椅	lún yǐ	车	wheelchair
轮子	lún zi	车	wheel; (derog.) Falun Gong practitioner
论文	lùn wén	讠	paper; treatise; thesis
落	là	艹	to leave out; to be missing; to leave behind or forget to bring
毛巾	máo jīn	毛	towel
毛衣	máo yī	毛	(wool) sweater
帽子	mào zi	巾	hat; cap; (fig.) label
没错	méi cuò	氵	that's right; sure!; rest assured!
没法儿	méifǎr5	氵	Can't
没想到	méi xiǎng dào	氵	didn't expect
美金	Měi jīn	羊	US dollar; USD
美女	měi nǚ	羊	beautiful woman
梦	mèng	木	dream; (bound form) to dream
梦见	mèng jiàn	木	to dream about (sth or sb); to see in a dream
梦想	mèng xiǎng	木	(fig.) to dream of; dream
秘密	mì mì	禾	secret; private; confidential; clandestine; a secret
秘书	mì shū	禾	secretary
密	mì	宀	secret; confidential; close
密码	mì mǎ	宀	cipher; secret code; password; PIN
密切	mì qiè	宀	close; familiar; intimate
免费	miǎn fèi	儿	free (of charge)
面临	miàn lín	面	to face sth; to be confronted with
面试	miàn shì	面	to be interviewed (as a candidate); interview
描述	miáo shù	扌	to describe; description
描写	miáo xiě	扌	to describe; to depict; to portray
名牌儿	míngpáir5	口	Famous brand
名片	míng piàn	口	(business) card
名人	míng rén	口	personage; celebrity
摸	mō	扌	to feel with the hand; to touch; to stroke
模特儿	mó tè r	木	(fashion) model (loanword)
模型	mó xíng	木	model; mold; matrix
末	mò	木	tip; end; final stage
默默	mò mò	黑	in silence; not speaking
哪怕	nǎ pà	口	even; even if; even though
男女	nán nǚ	田	male-female; male and female
男士	nán shì	田	man; gentleman
难免	nán miǎn	又	hard to avoid; difficult to escape from; will inevitably
脑袋	nǎo dai	⺼	head; skull; brains
闹	nào	门	variant of 闹
闹钟	nào zhōng	门	alarm clock
内部	nèi bù	入	interior; inside (part, section); internal
内科	nèi kē	入	internal medicine; general medicine
能干	néng gàn	⺼	capable; competent
宁静	níng jìng	宀	tranquil; tranquility; serenity
浓	nóng	氵	concentrated; dense; strong (smell etc)
女士	nǚ shì	女	lady; madam; Miss
暖气	nuǎn qì	日	central heating; heater; warm air
拍照	pāi zhào	扌	to take a picture
排列	pái liè	扌	to arrange in order; (math.) permutation
牌	pái	片	mahjong tile; playing card; game pieces
盘	pán	皿	plate; dish; tray
盘子	pán zi	皿	tray; plate; dish
胖子	pàng zi	⺼	fat person; fatty
培训	péi xùn	土	to cultivate; to train; to groom
培训班	péi xùn bān	土	training class
培养	péi yǎng	土	to cultivate; to breed; to foster
培育	péi yù	土	to train; to breed
批	pī	扌	to ascertain; to act on; to criticize
片面	piàn miàn	片	unilateral; one-sided
品质	pǐn zhì	口	character; intrinsic quality (of a person); quality (of a product or service, or as in "quality of life", "air quality" etc)
平方	píng fāng	广	square (as in square foot, square mile, square root)
平静	píng jìng	广	tranquil; undisturbed; serene
平均	píng jūn	广	average; on average; evenly; in equal proportions
平稳	píng wěn	广	smooth; steady
迫切	pò qiè	辶	urgent; pressing
破产	pò chǎn	石	to go bankrupt; to become impoverished; bankruptcy
妻子	qī zǐ	女	wife and children
期待	qī dài	月	to look forward to; to await; expectation
期间	qī jiān	月	period of time; time; time period
期末	qī mò	月	end of term
期限	qī xiàn	月	time limit; deadline; allotted time
期中	qī zhōng	月	interim; midterm
其余	qí yú	八	the rest; the others; remaining
企业	qǐ yè	人	company; firm; enterprise; corporation
气球	qì qiú	气	balloon
汽水	qì shuǐ	氵	soda pop; carbonated soft drink
汽油	qì yóu	氵	gasoline
器官	qì guān	口	(physiology) organ; apparatus
前头	qián tou	刂	in front; at the head; ahead
前途	qián tú	刂	prospects; future outlook; journey
浅	jiān	氵	sound of moving water
巧克力	qiǎo kè lì	工	chocolate (loanword)
切	qiē	刀	to cut; to slice; to carve; (math) tangential
亲爱	qīn ài	立	dear; beloved; darling
亲密	qīn mì	立	intimate; close
青春	qīng chūn	青	youth; youthfulness
轻松	qīng sōng	车	light; gentle; relaxed
轻易	qīng yì	车	easily; lightly; rashly
清醒	qīng xǐng	氵	clear-headed; sober; awake
情景	qíng jǐng	忄	scene; spectacle; circumstances
穷	qióng	穴	poor; destitute; to use up
穷人	qióng rén	穴	poor people; the poor
秋季	qiū jì	禾	autumn; fall
趋势	qū shì	走	trend; tendency
圈	juān	囗	to confine; to lock up; to pen in
权利	quán lì	木	right (i.e. an entitlement to sth); (classical) power and wealth
却	què	卩	old variant of 却
确认	què rèn	石	to confirm; to verify; confirmation
然而	rán ér	灬	however; yet; but
燃料	rán liào	火	fuel
燃烧	rán shāo	火	to ignite; to combust; to burn
热闹	rè nao	灬	bustling with noise and excitement; lively
热心	rè xīn	灬	enthusiastic; ardent; zealous
人家	rén jiā	人	household; dwelling; family
日记	rì jì	日	diary
日历	rì lì	日	calendar
如今	rú jīn	女	nowadays; now
弱	ruò	弓	weak; feeble; young; inferior; not as good as
伞	sǎn	人	umbrella; parasol
散	sàn	攵	variant of 散
扫	sǎo	扌	to sweep
色	sè	色	color; look; appearance
色彩	sè cǎi	色	tint; coloring; coloration; (fig.) flavor; character
晒	shài	日	variant of 晒
闪	shǎn	门	to dodge; to duck out of the way; to beat it
闪电	shǎn diàn	门	lightning
善良	shàn liáng	口	good and honest; kindhearted
善于	shàn yú	口	to be good at; to be adept at
伤害	shāng hài	亻	to injure; to harm
商务	shāng wù	口	commercial affairs; commercial; commerce
赏	shǎng	贝	to bestow (a reward); to give (to an inferior); to hand down
上个月	shàng gè yuè	一	last month
上楼	shàng lóu	一	to go upstairs
上门	shàng mén	一	to drop in; to visit; to lock a door
烧	shāo	火	to burn; to cook; to stew
设施	shè shī	讠	facilities; installation
设置	shè zhì	讠	to set up; to install
申请	shēn qǐng	田	to apply for sth; application form
身材	shēn cái	身	stature; build (height and weight); figure
身份	shēn fèn	身	identity; aspect of one's identity (i.e. sth that one is – mayor, father, permanent resident etc); role
身高	shēn gāo	身	(a person's) height
深厚	shēn hòu	氵	deep; profound
甚至	shèn zhì	甘	even; so much so that
神话	shén huà	礻	legend; fairy tale; myth
神秘	shén mì	礻	mysterious; mystery
失败	shī bài	大	to be defeated; to lose; to fail (e.g. experiments)
失望	shī wàng	大	disappointed; to lose hope; to despair
失业	shī yè	大	unemployment; to lose one's job
诗	shī	讠	poem; poetry; verse
诗人	shī rén	讠	bard; poet
湿	shī	氵	variant of 湿
实施	shí shī	宀	to implement; to carry out
实用	shí yòng	宀	practical; functional; pragmatic
食堂	shí táng	食	dining hall; cafeteria
使劲	shǐ jìn	亻	to exert all one's strength
士兵	shì bīng	士	soldier
市区	shì qū	巾	urban district; downtown; city center
似的	shì de	亻	seems as if; rather like; Taiwan pr. [sì de]
似乎	sì hū	亻	it seems; seemingly; as if
事物	shì wù	亅	thing; object
事先	shì xiān	亅	in advance; before the event; beforehand
试卷	shì juàn	讠	examination paper; test paper
是否	shì fǒu	日	whether (or not); if; is or isn't
收回	shōu huí	攵	to regain; to retake; to take back
收获	shōu huò	攵	variant of 收获
收益	shōu yì	攵	earnings; profit
手工	shǒu gōng	手	handwork; manual
手里	shǒu lǐ	手	in hand; (a situation is) in sb's hands
手术	shǒu shù	手	(surgical) operation; surgery
手套	shǒu tào	手	glove; mitten
守	shǒu	宀	to guard; to defend; to keep watch
首	shǒu	首	head; chief; first (occasion, thing etc)
受不了	shòu bù liǎo	又	unbearable; unable to endure; can't stand
售货员	shòu huò yuán	口	salesperson
叔叔	shū shu	又	father's younger brother; uncle; Taiwan pr. [shú shu]
舒适	shū shì	舌	cozy; snug
熟练	shú liàn	灬	practiced; proficient; skilled
暑假	shǔ jià	日	summer vacation
树林	shù lín	木	woods; grove; forest
树叶	shù yè	木	tree leaves
数据	shù jù	攵	data
数码	shù mǎ	攵	number; numerals; figures
刷	shuā	刂	to brush; to paint; to daub
刷牙	shuā yá	刂	to brush one's teeth
刷子	shuā zi	刂	brush; scrub
帅	shuài	巾	(bound form) commander-in-chief; (bound form) to lead; to command; handsome; graceful; dashing; elegant
帅哥	shuài gē	巾	handsome guy; lady-killer; handsome (form of address)
睡着	shuì zháo	目	to fall asleep
顺序	shùn xù	页	sequence; order
说不定	shuō bu dìng	讠	can't say for sure; maybe
说服	shuō fú	讠	to persuade; to convince; to talk sb over
思考	sī kǎo	心	to reflect on; to ponder over
松	sōng	木	pine
松树	sōng shù	木	pine; pine tree
塑料	sù liào	土	plastics
塑料袋	sù liào dài	土	plastic bag
酸	suān	酉	sour; tart; sick at heart
酸奶	suān nǎi	酉	yogurt
随手	suí shǒu	阝	conveniently; without extra trouble; while doing it
孙女	sūn nǚ	子	son's daughter; granddaughter
孙子	sūn zi	子	grandson; son's son
缩短	suō duǎn	纟	to curtail; to cut down
缩小	suō xiǎo	纟	to reduce; to decrease; to shrink
台阶	tái jiē	口	steps; flight of steps; step (over obstacle)
台上	tái shàng	口	on stage
躺	tǎng	身	to recline; to lie down
套餐	tào cān	大	set meal; (fig.) product or service package (e.g. for a cell phone subscription)
特价	tè jià	牛	special price
特殊	tè shū	牛	special; particular; unusual
特征	tè zhēng	牛	characteristic; diagnostic property; distinctive feature
提供	tí gōng	扌	to offer; to supply; to provide
提醒	tí xǐng	扌	to remind; to call attention to; to warn of
体操	tǐ cāo	亻	gymnastic; gymnastics
体检	tǐ jiǎn	亻	abbr. for 体格检查
体重	tǐ zhòng	亻	body weight
替	tì	曰	to substitute for; to take the place of; to replace
替代	tì dài	曰	to substitute for; to replace; to supersede
天真	tiān zhēn	大	naive; innocent; artless
填	tián	土	to fill or stuff; (of a form etc) to fill in
填空	tián kòng	土	to fill a job vacancy; to fill in a blank (e.g. on questionnaire or exam paper)
挑	tiāo	扌	to carry on a shoulder pole; to choose; to pick
挑选	tiāo xuǎn	扌	to choose; to select
挑战	tiǎo zhàn	扌	to challenge; challenge
贴	tiē	贝	to stick; to paste; to post (e.g. on a blog)
停下	tíng xià	亻	to stop
通知书	tōng zhī shū	辶	written notice
同情	tóng qíng	口	to sympathize with; sympathy
童话	tóng huà	立	children's fairy tales
童年	tóng nián	立	childhood
统计	tǒng jì	纟	statistics; to count; to add up
统一	tǒng yī	纟	to unify; to integrate; unified; integrated
痛快	tòng kuài	疒	delighted; to one's heart's content; straightforward
投	tóu	扌	to cast; to send; to throw oneself (into the river etc)
投入	tóu rù	扌	to throw into; to put into; to throw oneself into
投诉	tóu sù	扌	complaint; to complain; to register a complaint (esp. as a customer)
投资	tóu zī	扌	investment; to invest
透	tòu	辶	(bound form) to penetrate; to seep through; to tell secretly; to leak; thoroughly; through and through
透明	tòu míng	辶	transparent; (fig.) transparent; open to scrutiny
图案	tú àn	囗	design; pattern
途中	tú zhōng	辶	en route
土地	tǔ dì	土	land; soil; territory
推迟	tuī chí	扌	to postpone; to put off; to defer
推销	tuī xiāo	扌	to market; to sell
脱	tuō	⺼	to shed; to take off; to escape
袜子	wà zi	衤	socks; stockings
外汇	wài huì	夕	foreign (currency) exchange
外交官	wài jiāo guān	夕	diplomat
外套	wài tào	夕	coat; jacket
弯	wān	弓	to bend; bent; a bend; a turn (in a road etc)
晚点	wǎn diǎn	日	(of trains etc) late; delayed; behind schedule
万一	wàn yī	一	just in case; if by any chance; contingency
王	wáng	王	king or monarch; best or strongest of its type; grand
网络	wǎng luò	网	network (computing, telecommunications, transport etc)
网址	wǎng zhǐ	网	website; web address; URL
微笑	wēi xiào	彳	smile; to smile
微信	Wēi xìn	彳	Weixin or WeChat (mobile text and voice messaging service developed by Tencent 腾讯)
围巾	wéi jīn	囗	scarf; shawl
维持	wéi chí	纟	to keep; to maintain; to preserve
维护	wéi hù	纟	to defend; to safeguard; to protect
维修	wéi xiū	纟	maintenance (of equipment); to protect and maintain
尾巴	wěi ba	尸	tail; colloquial pr. [yǐ ba]
未必	wèi bì	木	not necessarily; maybe not
未来	wèi lái	木	future; tomorrow; approaching
位于	wèi yú	亻	to be located at; to be situated at; to lie
位置	wèi zhi	亻	position; place; seat
味儿	wèi r	口	taste
稳	wěn	禾	settled; steady; stable
稳定	wěn dìng	禾	steady; stable; stability
问候	wèn hòu	门	to give one's respects; to send a greeting; (fig.) (coll.) to make offensive reference to (somebody dear to the person to whom one is speaking)
无	wú	无	not to have; no; none
无法	wú fǎ	无	unable; incapable
无聊	wú liáo	无	bored; boring; senseless
无论	wú lùn	无	no matter what or how; regardless of whether...
无数	wú shù	无	countless; numberless; innumerable
无所谓	wú suǒ wèi	无	to be indifferent; not to matter; cannot be said to be
无限	wú xiàn	无	unlimited; unbounded
五颜六色	wǔ yán liù sè	二	multicolored; every color under the sun
误会	wù huì	讠	to misunderstand; to mistake; misunderstanding
吸	xī	口	to breathe; to suck in; to absorb
吸管	xī guǎn	口	(drinking) straw; pipette; eyedropper
吸收	xī shōu	口	to absorb; to assimilate; to ingest
吸烟	xī yān	口	to smoke
吸引	xī yǐn	口	to attract; to appeal to; to fascinate
喜爱	xǐ ài	口	to like; to love; to be fond of
系列	xì liè	糸	series; set
系统	xì tǒng	糸	system
细	xì	纟	thin or slender; finely particulate; thin and soft
细节	xì jié	纟	details; particulars
细致	xì zhì	纟	delicate; fine; careful
西瓜	xī guā	西	watermelon
下个月	xià gè yuè	一	next month
下降	xià jiàng	一	to decline; to drop; to fall
下楼	xià lóu	一	to go downstairs
下载	xià zǎi	一	to download; also pr. [xià zài]
夏季	xià jì	夊	summer
鲜	xiǎn	鱼	variant of 鲜
鲜花	xiān huā	鱼	flower; fresh flowers
鲜明	xiān míng	鱼	bright; clear-cut; distinct
咸	xián	口	all; everyone; each
显著	xiǎn zhù	日	outstanding; notable; remarkable
县	xiàn	厶	county
限制	xiàn zhì	阝	to restrict; to limit; to confine
相处	xiāng chǔ	目	to be in contact (with sb); to associate; to interact
相反	xiāng fǎn	目	opposite; contrary
相片	xiàng piàn	目	image; photograph
箱	xiāng	⺮	box; trunk; chest
箱子	xiāng zi	⺮	suitcase; chest; box
想念	xiǎng niàn	心	to miss; to remember with longing; to long to see again
想象	xiǎng xiàng	心	to imagine; to envision; imagination
项	xiàng	页	back of neck; item; thing
项目	xiàng mù	页	item; project; (sports) event
消化	xiāo huà	氵	to digest (food); (fig.) to absorb (information etc); to assimilate; to process
销售	xiāo shòu	钅	to sell; to market; sales (representative, agreement etc)
小吃	xiǎo chī	小	snack; refreshments
小伙子	xiǎo huǒ zi	小	young man; young guy; lad
小型	xiǎo xíng	小	small scale; small size
效率	xiào lǜ	攵	efficiency
些	xiē	二	classifier indicating a small amount or small number greater than 1: some, a few, several
心理	xīn lǐ	心	psychology; mentality
新郎	xīn láng	斤	bridegroom; groom
新娘	xīn niáng	斤	bride
新鲜	xīn xiān	斤	fresh (experience, food etc); freshness; novel
新型	xīn xíng	斤	new type; new kind
行业	háng yè	行	trade; profession; industry; business
形容	xíng róng	彡	to describe; (literary) countenance; appearance
形势	xíng shì	彡	circumstances; situation; terrain
型	xíng	土	mold; type; style
型号	xíng hào	土	model (particular version of a manufactured article); type (product specification in terms of color, size etc)
醒	xǐng	酉	to wake up; to be awake; to become aware
兴奋	xīng fèn	八	excited; excitement; (physiology) excitation
兴趣	xìng qù	八	interest (desire to know about sth); interest (thing in which one is interested); hobby
性质	xìng zhì	忄	nature; characteristic
兄弟	xiōng dì	儿	brothers; younger brother; I, me (humble term used by men in public speech)
胸部	xiōng bù	⺼	chest; bosom
修理	xiū lǐ	亻	to repair; to fix; to prune
选择	xuǎn zé	辶	to select; to pick; choice
学分	xué fēn	子	course credit
学年	xué nián	子	academic year
学时	xué shí	子	class hour; period
学术	xué shù	子	learning; science; academic
学问	xué wèn	子	learning; knowledge
寻找	xún zhǎo	彐	to seek; to look for
迅速	xùn sù	辶	rapid; speedy; fast
牙	yá	牙	tooth; ivory
牙刷	yá shuā	牙	toothbrush
亚运会	Yà yùn huì	一	Asian Games
呀	ya	口	(particle equivalent to 啊 after a vowel, expressing surprise or doubt)
延期	yán qī	廴	to delay; to extend; to postpone
延续	yán xù	廴	to continue; to go on; to last
延长	yán cháng	廴	to prolong; to extend; to delay
严	yán	一	tight (closely sealed); stern; strict
严格	yán gé	一	strict; stringent; tight
严重	yán zhòng	一	grave; serious; severe
研究	yán jiū	石	research; a study; to research
研究生	yán jiū shēng	石	graduate student; postgraduate student; research student
研制	yán zhì	石	to research and manufacture; to research and to develop
盐	yán	皿	salt
眼镜	yǎn jìng	目	spectacles; eyeglasses
眼泪	yǎn lèi	目	tears; crying
眼里	yǎnli	目	In the eyes
演讲	yǎn jiǎng	氵	lecture; to make a speech
阳台	yáng tái	阝	variant of 阳台
养成	yǎng chéng	丷	to cultivate; to raise; to form (a habit)
腰	yāo	⺼	waist; lower back; pocket
摇	yáo	扌	to shake; to rock; to row
药物	yào wù	艹	medicaments; pharmaceuticals; medication
业余	yè yú	一	in one's spare time; outside working hours; amateur (historian etc)
叶子	yè zi	口	leaf; (slang) marijuana
一般来说	yī bān lái shuō	一	generally speaking
一律	yī lǜ	一	same; uniformly; all
一再	yī zài	一	repeatedly
一致	yī zhì	一	unanimous; identical (views or opinions)
医疗	yī liáo	匸	medical treatment
医学	yī xué	匸	medicine; medical science; study of medicine
依靠	yī kào	亻	to rely on sth (for support etc); to depend on
依然	yī rán	亻	still; as before
移	yí	禾	to move; to shift; to change
移动	yí dòng	禾	to move; movement; migration
移民	yí mín	禾	to immigrate; to migrate; emigrant
遗产	yí chǎn	辶	heritage; legacy; inheritance
遗传	yí chuán	辶	heredity; to inherit (a trait); to pass on (to one's offspring)
疑问	yí wèn	疋	question; interrogation; doubt
以及	yǐ jí	人	as well as; too; and
以内	yǐ nèi	人	within; less than
义务	yì wù	丿	duty; obligation; volunteer (work etc)
议论	yì lùn	讠	to comment; to talk about; to discuss
引	yǐn	弓	to draw (e.g. a bow); to pull; to stretch sth
引导	yǐn dǎo	弓	to guide; to lead (around); to conduct
引进	yǐn jìn	弓	to recommend; to introduce (from outside)
引起	yǐn qǐ	弓	to give rise to; to lead to; to cause; to arouse
应	yīng	广	to agree (to do sth); should; ought to
英勇	yīng yǒng	艹	heroic; gallant; valiant
营业	yíng yè	艹	to do business; to trade
赢得	yíng dé	贝	to win; to gain
影子	yǐng zi	彡	shadow; reflection; (fig.) hint
勇敢	yǒng gǎn	力	brave; courageous
勇气	yǒng qì	力	courage; valor
用途	yòng tú	用	use; application
优良	yōu liáng	亻	fine; good; first-rate
优美	yōu měi	亻	graceful; fine; elegant
优秀	yōu xiù	亻	outstanding; excellent
邮局	yóu jú	阝	post office
有劲儿	yǒujìnr5	月	Strength
有趣	yǒu qù	月	interesting; fascinating; amusing
有限	yǒu xiàn	月	limited; finite
幼儿园	yòu ér yuán	幺	kindergarten; nursery school
于是	yú shì	二	thereupon; as a result; consequently; thus; hence
语法	yǔ fǎ	讠	grammar
语音	yǔ yīn	讠	speech sounds; pronunciation; colloquial (rather than literary) pronunciation of a Chinese character
玉	yù	玉	jade
玉米	yù mǐ	玉	corn; maize
预测	yù cè	页	to forecast; to predict
预订	yù dìng	页	to place an order; to book ahead
遇	yù	辶	to meet; to encounter; to treat
遇到	yù dào	辶	to meet; to run into; to come across
遇见	yù jiàn	辶	to meet
原料	yuán liào	厂	raw material
原则	yuán zé	厂	principle; doctrine
圆	yuán	囗	circle; round; circular
圆满	yuán mǎn	囗	satisfactory; consummate; perfect
约会	yuē huì	纟	appointment; engagement; date
月底	yuè dǐ	月	end of the month
阅读	yuè dú	门	to read; reading
运动会	yùn dòng huì	辶	sports competition
运动员	yùn dòng yuán	辶	athlete
运气	yùn qi	辶	luck (good or bad)
运用	yùn yòng	辶	to use; to put to use
再三	zài sān	冂	over and over again; again and again
在乎	zài hu	土	to care about; equivalent of 在于
在于	zài yú	土	to be in; to lie in; to consist in
赞成	zàn chéng	贝	to approve; to endorse; (literary) to assist
赞赏	zàn shǎng	贝	to admire; to praise; to appreciate
赞助	zàn zhù	贝	to support; to assist; to sponsor
造型	zào xíng	辶	to model; to shape; appearance
战斗	zhàn dòu	戈	to fight; to engage in combat; struggle
战胜	zhàn shèng	戈	to prevail over; to defeat; to surmount
战士	zhàn shì	戈	fighter; soldier; warrior
战争	zhàn zhēng	戈	war; conflict
长途	cháng tú	长	long distance
丈夫	zhàng fu	一	husband
招呼	zhāo hu	扌	to call out to; to greet; to say hello to
召开	zhào kāi	口	to convene (a conference or meeting); to convoke; to call together
折	shé	扌	to snap; to break (a stick, a bone etc); (bound form) to sustain a loss (in business)
着火	zháo huǒ	目	to catch fire
着急	zháo jí	目	to worry; to feel anxious; to feel a sense of urgency; to be in a hurry; Taiwan pr. [zhāo jí]
著名	zhù míng	艹	famous; noted; well-known
著作	zhù zuò	艹	to write; literary work; book
针	zhēn	钅	needle; pin; injection
针对	zhēn duì	钅	to target; to focus on; to be aimed at or against
阵	zhèn	阝	disposition of troops; wave; spate
争论	zhēng lùn	亅	to argue; to debate; to contend
征服	zhēng fú	彳	to conquer; to subdue; to vanquish
征求	zhēng qiú	彳	to solicit; to seek; to request (opinions, feedback etc)
政府	zhèng fǔ	攵	government
政治	zhèng zhì	攵	politics; political
之后	zhī hòu	丿	after; behind; (at the beginning of a sentence) afterwards; since then
之间	zhī jiān	丿	(after a noun) between; among; amid; (used after certain bisyllabic words to form expressions indicating a short period of time, e.g. 弹指之间)
之前	zhī qián	丿	before; prior to; ago
之一	zhī yī	丿	one of (sth); one out of a multitude; one (third, quarter, percent etc)
植物	zhí wù	木	plant; vegetation
指挥	zhǐ huī	扌	to conduct; to command; to direct
制订	zhì dìng	刂	to work out; to formulate
治	zhì	氵	to rule; to govern; to manage
治疗	zhì liáo	氵	to treat (an illness); medical treatment; therapy
质量	zhì liàng	厂	quality; (physics) mass
智力	zhì lì	日	intelligence; intellect
智能	zhì néng	日	intelligent; able; smart (phone, system, bomb etc)
中奖	zhòng jiǎng	丨	to win a prize (in a lottery etc)
中介	zhōng jiè	丨	to act as intermediary; to link; intermediate
种类	zhǒng lèi	禾	kind; genus; type
种植	zhòng zhí	禾	to plant; to grow (a crop); to cultivate
重量	zhòng liàng	里	weight
逐步	zhú bù	辶	progressively; step by step
逐渐	zhú jiàn	辶	gradually
主题	zhǔ tí	丶	theme; subject
主席	zhǔ xí	丶	chairperson; premier; chairman
祝福	zhù fú	礻	blessings; to wish sb well
抓紧	zhuā jǐn	扌	to keep a firm grip on; to pay close attention to; to lose no time in (doing sth)
专心	zhuān xīn	一	to focus one's attention; to concentrate on (doing sth)
转动	zhuǎn dòng	车	to turn sth around; to swivel
转告	zhuǎn gào	车	to pass on; to communicate; to transmit
转身	zhuǎn shēn	车	(of a person) to turn round; to face about; (of a widow) to remarry (archaic)
转弯	zhuǎn wān	车	to turn; to go around a corner
转移	zhuǎn yí	车	to shift; to relocate; to transfer; (fig.) to shift (attention); to change (the subject etc); (medicine) to metastasize
装修	zhuāng xiū	衣	to decorate; interior decoration; to fit up
装置	zhuāng zhì	衣	to install; installation; equipment
追求	zhuī qiú	辶	to pursue (a goal etc) stubbornly; to seek after; to woo
准时	zhǔn shí	冫	on time; punctual; on schedule
资料	zī liào	贝	material; resources; data
资源	zī yuán	贝	natural resource (such as water or minerals); resource (such as manpower or tourism)
字母	zì mǔ	子	letter (of the alphabet)
自	zì	自	self; oneself; from
自信	zì xìn	自	to have confidence in oneself; self-confidence
综合	zōng hé	纟	comprehensive; composite; synthesized
总共	zǒng gòng	心	altogether; in sum; in all; in total
总理	zǒng lǐ	心	premier; prime minister
总统	zǒng tǒng	心	president (of a country)
总之	zǒng zhī	心	in a word; in short; in brief
阻止	zǔ zhǐ	阝	to prevent; to block
嘴巴	zuǐ ba	口	mouth; slap in the face
最初	zuì chū	曰	first; primary; initial
作出	zuò chū	亻	to put out; to come up with; to make (a choice, decision, proposal, response, comment etc)
作为	zuò wéi	亻	one's conduct; deed; activity
做梦	zuò mèng	亻	to dream; to have a dream; fig. illusion
''';

const hsk5Str = '''
安慰	ān wèi	宀	to comfort; to console
岸	àn	山	variant of 岸
岸上	àn shàng	山	ashore; on the riverbank
按摩	àn mó	扌	massage; to massage
拔	bá	扌	to pull up; to pull out; to draw out by suction
白酒	bái jiǔ	白	baijiu, a spirit usually distilled from sorghum; (Tw) white wine (abbr. for 酒)
拜访	bài fǎng	手	to pay a visit; to call on
版	bǎn	片	a register; block of printing; edition
扮演	bàn yǎn	扌	to play the role of; to act
棒	bàng	木	stick; club; cudgel
包围	bāo wéi	勹	to surround; to encircle; to hem in
包装	bāo zhuāng	勹	to pack; to package; to wrap
薄弱	bó ruò	艹	weak; frail
保卫	bǎo wèi	亻	to defend; to safeguard
保养	bǎo yǎng	亻	to take good care of (or conserve) one's health; to keep in good repair; to maintain
报答	bào dá	扌	to repay; to requite
报警	bào jǐng	扌	to sound an alarm; to report sth to the police
抱怨	bào yuàn	扌	to complain; to grumble; to harbor a complaint
悲剧	bēi jù	心	tragedy
悲伤	bēi shāng	心	sad; sorrowful
北极	běi jí	匕	the North Pole; the Arctic Pole; the north magnetic pole
背包	bēi bāo	⺼	knapsack; rucksack; infantry pack
被动	bèi dòng	衤	passive
辈	bèi	非	lifetime; generation; group of people
本人	běn rén	木	I; me; myself; oneself; yourself; himself; herself; the person concerned
鼻子	bí zi	鼻	nose
比方	bǐ fang	比	analogy; instance; for instance
比重	bǐ zhòng	比	proportion; specific gravity
彼此	bǐ cǐ	彳	each other; one another
必	bì	心	certainly; must; will
必需	bì xū	心	to need; to require; essential
毕竟	bì jìng	比	after all; all in all; when all is said and done
闭幕	bì mù	门	the curtain falls; lower the curtain; to come to an end (of a meeting)
闭幕式	bì mù shì	门	closing ceremony
边境	biān jìng	辶	frontier; border
编辑	biān jí	纟	to edit; to compile; editor
变动	biàn dòng	又	to change; to fluctuate; change
便利	biàn lì	亻	convenient; easy; to facilitate
便条	biàn tiáo	亻	(informal) note
便于	biàn yú	亻	easy to; convenient for
宾馆	bīn guǎn	宀	guesthouse; lodge; hotel
饼	bǐng	饣	round flat cake; cookie; cake
饼干	bǐng gān	饣	biscuit; cracker; cookie
病毒	bìng dú	疒	virus
玻璃	bō li	王	glass; (slang) male homosexual
博客	bó kè	十	blog (loanword); weblog; blogger
博览会	bó lǎn huì	十	exposition; international fair
博士	bó shì	十	doctor; court academician (in feudal China); Ph.D.
博物馆	bó wù guǎn	十	museum
补偿	bǔ cháng	衤	to compensate; to make up
补贴	bǔ tiē	衤	to subsidize; subsidy; allowance
不曾	bù céng	一	hasn't yet; hasn't ever
不得了	bù dé liǎo	一	desperately serious; disastrous; extremely
不敢当	bù gǎn dāng	一	lit. I dare not (accept the honor); fig. I don't deserve your praise; you flatter me
不顾	bù gù	一	in spite of; regardless of
不利	bù lì	一	unfavorable; disadvantageous; harmful
不良	bù liáng	一	bad; harmful; unhealthy
不免	bù miǎn	一	inevitably
不耐烦	bù nài fán	一	impatient; to lose patience
不能不	bù néng bù	一	have to; cannot but
不时	bù shí	一	from time to time; now and then; occasionally
不停	bù tíng	一	incessant
不幸	bù xìng	一	misfortune; adversity; unfortunate
不许	bù xǔ	一	not to allow; must not; can't
不易	bù yì	一	not easy to do sth; difficult; unchanging
不止	bù zhǐ	一	incessantly; without end; more than
不足	bù zú	一	insufficient; lacking; deficiency
部位	bù wèi	阝	part (esp. of the body, but also of a vegetable (e.g. the root), or a garment (e.g. the sleeve) etc)
猜	cāi	犭	to guess
猜测	cāi cè	犭	to guess; to conjecture; to surmise
裁判	cái pàn	衣	judgment; to referee; umpire
采购	cǎi gòu	釆	to procure (for an enterprise etc); to purchase
彩票	cǎi piào	彡	lottery ticket
餐馆	cān guǎn	食	restaurant
餐厅	cān tīng	食	dining hall; dining room; restaurant
餐饮	cān yǐn	食	food and beverage; catering; repast
草原	cǎo yuán	艹	grassland; prairie
册	cè	冂	book; booklet; classifier for books
层次	céng cì	尸	layer; level; gradation
叉	chā	又	fork; pitchfork; prong
叉子	chā zi	又	fork
插	chā	扌	to insert; stick in; pierce
查询	chá xún	木	to check; to inquire; to consult (a document etc)
差别	chā bié	工	difference; distinction; disparity
差点儿	chà diǎn r	工	erhua variant of 差点; almost; nearly
差距	chā jù	工	disparity; gap
差一点儿	chà yī diǎn r	工	erhua variant of 差一点; almost; nearly
拆	chāi	扌	to tear open; to tear down; to tear apart
拆除	chāi chú	扌	to tear down; to demolish; to dismantle
产业	chǎn yè	亠	industry; estate; property
肠	cháng	⺼	intestines
尝	cháng	⺌	to taste; to try (food); to experience; (literary) ever; once
尝试	cháng shì	⺌	to try; to attempt
厂长	chǎng zhǎng	厂	factory director
场面	chǎng miàn	土	scene; spectacle; occasion
倡导	chàng dǎo	亻	to advocate; to initiate; to propose
超越	chāo yuè	走	to surpass; to exceed; to transcend
车主	chē zhǔ	车	vehicle owner
称号	chēng hào	禾	name; term of address; title
成本	chéng běn	戈	(manufacturing, production etc) costs
成交	chéng jiāo	戈	to complete a contract; to reach a deal
成效	chéng xiào	戈	effect; result
成语	chéng yǔ	戈	Chinese set expression, typically of 4 characters, often alluding to a story or historical quotation; idiom; proverb
承办	chéng bàn	手	to undertake; to accept a contract
城里	chénglǐ	土	In the city
乘	chéng	丿	to ride; to mount; to make use of
乘车	chéng chē	丿	to ride (in a car or carriage); to drive; to motor
乘客	chéng kè	丿	passenger
乘坐	chéng zuò	丿	to ride (in a vehicle)
吃力	chī lì	口	to entail strenuous effort; to toil at a task; strenuous
池子	chí zi	氵	pond; bathhouse pool; dance floor of a ballroom
迟	chí	辶	late; delayed; slow
充足	chōng zú	儿	adequate; sufficient; abundant
冲动	chōng dòng	冫	to have an urge; to be impetuous; impulse
冲突	chōng tū	冫	conflict; to conflict; clash of opposing forces
愁	chóu	心	to worry about
丑	chǒu	一	clown; 2nd earthly branch: 1-3 a.m., 12th solar month (6th January to 3rd February), year of the Ox; ancient Chinese compass point: 30°
臭	chòu	自	stench; smelly; to smell (bad)
出版	chū bǎn	凵	to publish
出差	chū chāi	凵	to go on an official or business trip
出汗	chū hàn	凵	to perspire; to sweat
出于	chū yú	凵	due to; to stem from
初期	chū qī	刀	initial stage; beginning period
除非	chú fēi	阝	only if (..., or otherwise, ...); only when; only in the case that
除夕	Chú xī	阝	lunar New Year's Eve
厨房	chú fáng	厂	kitchen
处罚	chǔ fá	夂	to penalize; to punish
处分	chǔ fèn	夂	to discipline sb; to punish; disciplinary action
处在	chǔ zài	夂	to be situated at; to find oneself at
传达	chuán dá	亻	to pass on; to convey; to relay
传递	chuán dì	亻	to transmit; to pass on to sb else; (math.) transitive
传真	chuán zhēn	亻	fax; facsimile
窗帘	chuāng lián	穴	window curtains
闯	chuǎng	门	to rush; to charge; to dash
创立	chuàng lì	刂	to establish; to set up; to found
辞典	cí diǎn	舌	dictionary (variant of 词典)
辞职	cí zhí	舌	to resign
此后	cǐ hòu	止	after this; afterwards; hereafter
此刻	cǐ kè	止	this moment; now; at present
此时	cǐ shí	止	now; this moment
聪明	cōng ming	耳	intelligent; clever; bright
从而	cóng ér	人	thus; thereby
从中	cóng zhōng	人	from within; therefrom
脆	cuì	⺼	old variant of 脆
存款	cún kuǎn	子	to deposit money (in a bank etc); bank savings; bank deposit
寸	cùn	寸	a unit of length; inch; thumb
达成	dá chéng	辶	to reach (an agreement); to accomplish
答	dā	⺮	bound form having the same meaning as the free word 答, used in 答应, 理 etc
答复	dá fù	⺮	variant of 答复
打扮	dǎ ban	扌	to decorate; to dress; to make up
打包	dǎ bāo	扌	to wrap; to pack; to put leftovers in a doggy bag for take-out; (computing) to package (i.e. create an archive file)
打击	dǎ jī	扌	to hit; to strike; to attack
打架	dǎ jià	扌	to fight; to scuffle; to come to blows
打扰	dǎ rǎo	扌	to disturb; to bother; to trouble
大胆	dà dǎn	大	brazen; audacious; outrageous
大都	dà dōu	大	for the most part; on the whole; also pr. [dà dū]
大纲	dà gāng	大	synopsis; outline; program
大伙儿	dà huǒ r	大	erhua variant of 大伙; everybody; everyone
大奖赛	dà jiǎng sài	大	grand prix
大脑	dà nǎo	大	brain; cerebrum
大事	dà shì	大	major event; major political event (war or change of regime); major social event (wedding or funeral)
大厅	dà tīng	大	hall; lounge
大象	dà xiàng	大	elephant
大熊猫	dà xióng māo	大	giant panda (Ailuropoda melanoleuca)
大于	dà yú	大	greater than; bigger than; more than
大致	dà zhì	大	more or less; roughly; approximately
呆	dāi	口	foolish; stupid; expressionless
代价	dài jià	亻	price; cost; consideration (in share dealing)
代理	dài lǐ	亻	to act on behalf of sb in a responsible position; to act as an agent or proxy; surrogate
带有	dài yǒu	巾	to have as a feature or characteristic; to have an element of (confidence, sweetness, malevolence etc); to carry (a pathogen, connotation etc)
待	dāi	彳	to stay
贷款	dài kuǎn	贝	a loan; to provide a loan (e.g. bank); to raise a loan (from e.g. a bank)
单一	dān yī	丷	single; only; sole
胆	dǎn	⺼	gall bladder; courage; guts
胆小	dǎn xiǎo	⺼	cowardice; timid
弹	dàn	弓	crossball; bullet; shot
蛋糕	dàn gāo	虫	cake
当场	dāng chǎng	⺌	at the scene; on the spot
当代	dāng dài	⺌	the present age; the contemporary era
当年	dāng nián	⺌	in those days; then; in those years
当前	dāng qián	⺌	the present time; to be faced with
当选	dāng xuǎn	⺌	to be elected; to be selected
挡	dǎng	扌	to resist; to obstruct; to hinder
到来	dào lái	刂	to arrive; arrival; advent
倒是	dào shi	亻	contrary to what one might expect; actually; contrariwise
道德	dào dé	辶	virtue; morality; ethics
地带	dì dài	土	zone
地形	dì xíng	土	topography; terrain; landform
地震	dì zhèn	土	earthquake
得了	dé le	彳	all right!; that's enough!
得以	dé yǐ	彳	able to; so that sb can; enabling
等候	děng hòu	⺮	to wait; to wait for
等级	děng jí	⺮	grade; rank; status
低于	dī yú	亻	to be lower than
递	dì	辶	to hand over; to pass on; to deliver; (bound form) progressively; in the proper order
递给	dì gěi	辶	to hand it (i.e. the aforementioned item) to (sb)
典礼	diǎn lǐ	八	celebration; ceremony
点燃	diǎn rán	灬	to ignite; to set on fire; aflame
电池	diàn chí	曰	battery
电饭锅	diàn fàn guō	曰	electric rice cooker
电子版	diàn zǐ bǎn	曰	electronic edition; digital version
调动	diào dòng	讠	to transfer; to maneuver (troops etc); movement of personnel
调节	tiáo jié	讠	to adjust; to regulate; to harmonize
调解	tiáo jiě	讠	to mediate; to bring parties to an agreement
丢	diū	一	to lose; to put aside; to throw
动机	dòng jī	力	motive; motivation
动手	dòng shǒu	力	to set about (a task); to hit; to punch
动态	dòng tài	力	movement; motion; development
动员	dòng yuán	力	to mobilize; mobilization
冻	dòng	冫	to freeze; to feel very cold; aspic or jelly
洞	dòng	氵	cave; hole; zero (unambiguous spoken form when spelling out numbers)
豆制品	dòu zhì pǐn	豆	legume-based product; soybean product
毒	dú	母	poison; to poison; poisonous
堆	duī	土	to pile up; to heap up; a mass
对立	duì lì	寸	to oppose; to set sth against; to be antagonistic to
对应	duì yìng	寸	to correspond (to); to be equivalent to; to be a counterpart to
吨	dūn	口	ton (loanword); Taiwan pr. [dùn]
躲	duǒ	身	to hide; to dodge; to avoid
朵	duǒ	木	flower; earlobe; fig. item on both sides
儿女	ér nǚ	儿	children; sons and daughters; a young man and a young woman (in love)
耳朵	ěr duo	耳	ear; handle (on a cup)
二维码	èr wéi mǎ	二	two-dimensional barcode; QR code
发布	fā bù	又	to release; to issue; to announce
发觉	fā jué	又	to become aware; to detect; to realize
发射	fā shè	又	to shoot (a projectile); to fire (a rocket); to launch
发行	fā xíng	又	to publish; to issue (stocks, currency etc); to release
罚	fá	罒	to punish; to penalize
罚款	fá kuǎn	罒	to fine; penalty; fine (monetary)
法规	fǎ guī	氵	legislation; statute
法制	fǎ zhì	氵	legal system and institutions
繁荣	fán róng	糸	prosperous; booming (economy)
返回	fǎn huí	辶	to return to; to come (or go) back
防治	fáng zhì	阝	to prevent and cure; prevention and cure
放大	fàng dà	攵	to enlarge; to magnify
放弃	fàng qì	攵	to renounce; to abandon; to give up
分成	fēn chéng	刀	to divide (into); to split a bonus; to break into
分解	fēn jiě	刀	to resolve; to decompose; to break down
分类	fēn lèi	刀	to classify
分离	fēn lí	刀	to separate
分析	fēn xī	刀	to analyze; analysis
分享	fēn xiǎng	刀	to share (let others have some of sth good)
丰收	fēng shōu	丨	bumper harvest
风度	fēng dù	风	elegance (for men); elegant demeanor; grace
风光	fēng guāng	风	scene; view; sight
疯	fēng	疒	insane; mad; wild
疯狂	fēng kuáng	疒	crazy; frenzied; wild
扶	fú	扌	to support with the hand; to help sb up; to support oneself by holding onto something
服从	fú cóng	月	to obey (an order); to comply; to defer
幅	fú	巾	width; roll; classifier for textiles or pictures
幅度	fú dù	巾	width; extent; range
福利	fú lì	礻	material benefit; benefit in kind; (social) welfare
辅助	fǔ zhù	车	to assist; to aid; supplementary; auxiliary
负责人	fù zé rén	贝	person in charge
附件	fù jiàn	阝	enclosure; attachment (email); appendix
改革	gǎi gé	攵	reform; to reform
感想	gǎn xiǎng	心	impressions; reflections; thoughts
干脆	gān cuì	十	candid; direct and to the point; simply
干扰	gān rǎo	十	to disturb; to interfere; perturbation
干预	gān yù	十	to meddle; to intervene; intervention
钢笔	gāng bǐ	钅	fountain pen
钢琴	gāng qín	钅	piano
高大	gāo dà	高	tall; lofty; towering
高度	gāo dù	高	height; altitude; elevation
高跟鞋	gāo gēn xié	高	high-heeled shoes
高温	gāo wēn	高	high temperature
高于	gāo yú	高	greater than; to exceed
高原	gāo yuán	高	plateau
搞	gǎo	扌	to do; to make; to go in for
搞好	gǎo hǎo	扌	to do well at; to do a good job
歌曲	gē qǔ	欠	song
隔壁	gé bì	阝	next door; neighbor
个儿	gè r	丨	size; height; stature
跟前	gēn qián	足	the front (of); (in) front; (in) sb's presence
跟随	gēn suí	足	to follow
更换	gēng huàn	曰	to replace (a worn-out tire etc); to change (one's address etc)
更新	gēng xīn	曰	to replace the old with new; to renew; to renovate
工艺	gōng yì	工	arts and crafts; industrial arts
工艺品	gōng yì pǐn	工	handicraft article; handiwork
工作日	gōng zuò rì	工	workday; working day; weekday
公告	gōng gào	八	post; announcement
公认	gōng rèn	八	publicly known (to be); accepted (as)
公式	gōng shì	八	formula
公正	gōng zhèng	八	just; fair; equitable
共计	gòng jì	八	to sum up to; to total
共享	gòng xiǎng	八	to share; to enjoy together
沟	gōu	氵	ditch; gutter; groove
沟通	gōu tōng	氵	to join; to connect; to link up; to communicate
估计	gū jì	亻	to estimate; to reckon; (coll.) to suppose
古老	gǔ lǎo	口	ancient; old; age-old
鼓	gǔ	鼓	old variant of 鼓
鼓励	gǔ lì	鼓	to encourage
鼓掌	gǔ zhǎng	鼓	to applaud; to clap
顾问	gù wèn	页	adviser; consultant
关怀	guān huái	丷	care; solicitude; to show care for
关键	guān jiàn	丷	crucial point; crux; key
冠军	guàn jūn	冖	champion
光荣	guāng róng	儿	honor and glory; glorious
光线	guāng xiàn	儿	light ray; light; illumination
广	yǎn	广	"house on a cliff" radical in Chinese characters (Kangxi radical 53), occurring in 店, 序, 底 etc
广泛	guǎng fàn	广	extensive; wide range
规划	guī huà	见	to draw up a plan; to map out a program; a plan; a program
鬼	guǐ	鬼	disembodied spirit; ghost; devil; (suffix) person with a certain vice or addiction etc; sly; crafty; resourceful (variant of 诡)
柜子	guì zi	木	cupboard; cabinet
滚	gǔn	氵	to boil; to roll; to take a hike
锅	guō	钅	pot; pan; wok; cauldron; pot-shaped thing
国籍	guó jí	囗	nationality
国民	guó mín	囗	nationals; citizens; people of a nation
过度	guò dù	辶	excessive; over-; excess
过敏	guò mǐn	辶	oversensitive; allergic; allergy
过于	guò yú	辶	too much; excessively
咳	hāi	口	sound of sighing; (interjection expressing surprise, sorrow, regret, disappointment etc) oh; damn
害	hài	宀	to do harm to; to cause trouble to; harm
汗	hán	氵	see 汗, 汗国
好运	hǎo yùn	女	good luck
号召	hào zhào	口	to call; to appeal
合并	hé bìng	口	variant of 合并
合成	hé chéng	口	to compose; to constitute; compound
盒	hé	皿	small box; case
盒饭	hé fàn	皿	meal in a partitioned box
盒子	hé zi	皿	box; case
贺卡	hè kǎ	贝	greeting card; congratulation card
恨	hèn	忄	to hate; to regret
猴	hóu	犭	monkey
后悔	hòu huǐ	口	to regret; to feel remorse
胡同儿	hútòngr5	⺼	Alley
胡子	hú zi	⺼	beard; mustache or whiskers; facial hair
虎	hǔ	虎	tiger
华语	Huá yǔ	十	Chinese language
滑	huá	氵	to slip; to slide; slippery; smooth; sly; slippery; not to be trusted
化石	huà shí	匕	fossil
划分	huà fēn	刂	to divide up; to partition; to differentiate
画面	huà miàn	田	scene; tableau; picture
环节	huán jié	王	(zoology) segment (of the body of a worm, centipede etc); (fig.) a part of an integrated whole: aspect (of a project), element (of a policy), sector (of the economy), stage (of a process) etc
慌	huāng	忄	to get panicky; to lose one's head; (coll.) (after 得) unbearably
慌忙	huāng máng	忄	in a great rush; in a flurry
灰色	huī sè	火	gray; ash gray; grizzly
恢复	huī fù	忄	to reinstate; to resume; to restore
回报	huí bào	囗	(in) return; reciprocation; payback
回避	huí bì	囗	variant of 回避
回顾	huí gù	囗	to look back; to review
回收	huí shōu	囗	to recycle; to reclaim; to retrieve
回头	huí tóu	囗	to turn round; to turn one's head; later; by and by
回信	huí xìn	囗	to reply; to write back; letter written in reply
回忆	huí yì	囗	to recall; memories
汇款	huì kuǎn	氵	to remit money; remittance
会谈	huì tán	人	talks; discussions
活力	huó lì	氵	energy; vitality; vigor
活泼	huó po	氵	lively; vivacious; brisk
火柴	huǒ chái	火	match (for lighting fire)
火腿	huǒ tuǐ	火	ham
火灾	huǒ zāi	火	serious fire (in a city or a forest etc)
或是	huò shì	戈	or; either one or the other
机器人	jī qì rén	木	robot; android
机制	jī zhì	木	mechanism
肌肉	jī ròu	⺼	muscle; flesh
基地	jī dì	土	base (of operations); industrial or military base; al-Qaeda
基金	jī jīn	土	fund
即使	jí shǐ	卩	even if; even though
集团	jí tuán	隹	group; bloc; corporation
挤	jǐ	扌	to crowd in; to cram in; to force others aside
记忆	jì yì	讠	to remember; to recall; memory
技能	jì néng	扌	technical ability; skill
继承	jì chéng	纟	to inherit; to succeed to (the throne etc); to carry on (a tradition etc)
加热	jiā rè	力	to heat
加上	jiā shàng	力	plus; to put in; to add
加速	jiā sù	力	to speed up; to expedite
加以	jiā yǐ	力	in addition; moreover; (used before a disyllabic verb to indicate that the action of the verb is applied to sth or sb previously mentioned)
夹	jiā	一	to press from either side; to place in between; to sandwich
甲	jiǎ	田	first of the ten Heavenly Stems 干; (used for an unspecified person or thing); first (in a list, as a party to a contract etc)
价	jià	亻	price; value; (chemistry) valence
驾驶	jià shǐ	马	to pilot (ship, airplane etc); to drive
驾照	jià zhào	马	driver's license
坚定	jiān dìng	土	firm; steady; staunch
间接	jiàn jiē	门	indirect
肩	jiān	⺼	shoulder; to shoulder (responsibilities etc)
艰苦	jiān kǔ	又	difficult; hard; arduous
艰难	jiān nán	又	difficult; hard; challenging
减轻	jiǎn qīng	冫	to lighten; to ease; to alleviate
剪	jiǎn	刀	scissors; shears; clippers
剪刀	jiǎn dāo	刀	scissors
剪子	jiǎn zi	刀	clippers; scissors; shears
检验	jiǎn yàn	木	to inspect; to examine; to test
建造	jiàn zào	廴	to construct; to build
建筑	jiàn zhù	廴	to construct; building
健全	jiàn quán	亻	robust; sound
键	jiàn	钅	key (on a piano or computer keyboard); button (on a mouse or other device); chemical bond
键盘	jiàn pán	钅	keyboard
将	jiāng	丬	will; shall; to use
将要	jiāng yào	丬	will; shall; to be going to
奖励	jiǎng lì	大	to reward; reward (as encouragement)
交代	jiāo dài	亠	to transfer (duties to sb else); to give instructions; to tell (sb to do sth); to explain; to give an account; to brief
郊区	jiāo qū	阝	suburban district; outskirts; suburbs
胶带	jiāo dài	⺼	adhesive tape; magnetic tape
胶水	jiāo shuǐ	⺼	glue
脚步	jiǎo bù	⺼	footstep; step
接触	jiē chù	扌	to touch; to contact; access
接连	jiē lián	扌	on end; in a row; in succession
解除	jiě chú	角	to remove; to sack; to get rid of
解放	jiě fàng	角	to liberate; to emancipate; liberation
戒	jiè	戈	to guard against; to exhort; to admonish or warn
届	jiè	尸	to arrive at (place or time); period; to become due
今日	jīn rì	人	today
尽管	jǐn guǎn	尸	despite; although; even though
尽可能	jǐn kě néng	尸	as far as possible; to do one's utmost
紧紧	jǐn jǐn	糸	closely; tightly
近来	jìn lái	辶	recently; lately
进化	jìn huà	辶	evolution
经费	jīng fèi	纟	funds; expenditure
景象	jǐng xiàng	日	scene; sight (to behold)
警告	jǐng gào	言	to warn; to admonish
竞赛	jìng sài	立	to compete; to race; contest; competition; match; race
竞争	jìng zhēng	立	to compete; competition
酒鬼	jiǔ guǐ	酉	drunkard
救灾	jiù zāi	攵	to relieve disaster; to help disaster victims
居然	jū rán	户	unexpectedly; to one's surprise; go so far as to
局面	jú miàn	尸	aspect; phase; situation
局长	jú zhǎng	尸	bureau chief
举动	jǔ dòng	丶	act; action; activity
拒绝	jù jué	扌	to refuse; to decline; to reject
俱乐部	jù lè bù	亻	club (the organisation or its premises) (loanword)
剧本	jù běn	刂	script for play, opera, movie etc; screenplay; scenario
决不	jué bù	冫	not at all; simply (can) not
绝望	jué wàng	纟	to despair; to give up all hope; desperate
军人	jūn rén	车	serviceman; soldier; military personnel
开幕	kāi mù	廾	to open (a conference); to inaugurate
开幕式	kāi mù shì	廾	opening ceremony
看成	kàn chéng	目	to regard as
看出	kàn chū	目	to make out; to see
看待	kàn dài	目	to look upon; to regard
考核	kǎo hé	耂	to examine; to check up on; to assess
烤肉	kǎo ròu	火	barbecue (lit. roast meat)
烤鸭	kǎo yā	火	roast duck
靠近	kào jìn	非	to be close to; to approach; to draw near
颗	kē	页	classifier for small spheres, pearls, corn grains, teeth, hearts, satellites etc
可	kě	口	(prefix) can; may; able to; -able; to approve; to permit; to suit
可怜	kě lián	口	pitiful; pathetic; to have pity on
可惜	kě xī	口	it is a pity; what a pity; unfortunately
渴望	kě wàng	氵	to thirst for; to long for
客户	kè hù	宀	client; customer
客气	kè qi	宀	polite; courteous; formal
客厅	kè tīng	宀	drawing room (room for arriving guests); living room
课题	kè tí	讠	task; problem; issue
肯定	kěn dìng	⺼	to be certain; to be positive; assuredly
空中	kōng zhōng	穴	in the sky; in the air
控制	kòng zhì	扌	to control
口号	kǒu hào	口	slogan; catchphrase
库	kù	广	warehouse; storehouse; (file) library
快活	kuài huo	忄	happy; cheerful
宽度	kuān dù	宀	width
狂	kuáng	犭	mad; wild; violent
亏	kuī	二	deficiency; deficit; luckily
困扰	kùn rǎo	囗	to perplex; to disturb; to cause complications
来信	lái xìn	木	incoming letter; to send us a letter
烂	làn	火	soft; mushy; well-cooked and soft; to rot; to decompose
朗读	lǎng dú	月	to read aloud
浪漫	làng màn	氵	romantic
劳动	láo dòng	力	work; toil; physical labor
梨	lí	木	pear
礼	lǐ	礻	gift; rite; ceremony
礼拜	lǐ bài	礻	to attend a religious service; (coll.) week; (coll.) Sunday
礼貌	lǐ mào	礻	courtesy; politeness; manners; courteous; polite
厉害	lì hai	厂	(used to describe sb or sth that makes a very strong impression, whether favorable or unfavorable) terrible; intense; severe
立	lì	立	to stand; to set up; to establish
立场	lì chǎng	立	position; standpoint
利润	lì rùn	刂	profits
例外	lì wài	亻	exception; to be an exception
连接	lián jiē	辶	to link; to join; to connect
联络	lián luò	耳	to get in touch with; to contact; to stay in contact (with)
联想	lián xiǎng	耳	to associate (cognitively); to make an associative connection; mental association
脸盆	liǎn pén	⺼	washbowl; basin for washing hands and face
脸色	liǎn sè	⺼	complexion; look
恋爱	liàn ài	心	(romantic) love; in love; to have an affair
两岸	liǎng àn	一	bilateral; both shores; both sides
邻居	lín jū	阝	neighbor; next door
铃	líng	钅	(small) bell
铃声	líng shēng	钅	ring; ringtone; bell stroke
领带	lǐng dài	页	necktie
令	líng	人	used in 令; used in 狐 (Taiwan pr. [lìng])
流动	liú dòng	氵	to flow; to circulate; to go from place to place
流通	liú tōng	氵	to circulate; to distribute; circulation; distribution
漏	lòu	氵	to leak; to divulge; to leave out by mistake
漏洞	lòu dòng	氵	leak; hole; gap
率领	shuài lǐng	玄	to lead; to command; to head
逻辑	luó ji	辶	logic (loanword)
落实	luò shí	艹	practical; workable; to implement
码头	mǎ tóu	石	dock; pier; wharf
骂	mà	口	to scold; to abuse; to curse
买卖	mǎi mài	大	buying and selling; business; business transactions
漫画	màn huà	氵	caricature; cartoon; Japanese manga
漫长	màn cháng	氵	very long; endless
毛笔	máo bǐ	毛	writing brush
矛盾	máo dùn	矛	contradiction; conflicting views; contradictory
冒	mào	冂	old variant of 冒
贸易	mào yì	贝	(commercial) trade
煤	méi	火	coal
煤气	méi qì	火	coal gas; gas (fuel)
门诊	mén zhěn	门	outpatient service
迷人	mí rén	辶	fascinating; enchanting; charming
迷信	mí xìn	辶	superstition; to have a superstitious belief (in sth)
面貌	miàn mào	面	face; features; appearance; look
面子	miàn zi	面	outer surface; the outside of sth; social prestige; face
秒	miǎo	禾	second (unit of time); arc second (angular measurement unit); (coll.) instantly
敏感	mǐn gǎn	攵	sensitive; susceptible
明亮	míng liàng	日	bright; shining; glittering
明明	míng míng	日	obviously; plainly; undoubtedly
命令	mìng lìng	口	order; command
模范	mó fàn	木	model; fine example
模仿	mó fǎng	木	to imitate; to copy; to emulate
模糊	mó hu	木	vague; indistinct; fuzzy
模式	mó shì	木	mode; method; pattern
模样	mú yàng	木	look; style; appearance
摩擦	mó cā	手	friction; rubbing; chafing
摩托	mó tuō	手	motor (loanword); motorbike
目光	mù guāng	目	gaze; (fig.) attention; expression in one's eyes; look; (lit. and fig.) sight; vision
耐心	nài xīn	而	to be patient; patience
男性	nán xìng	田	the male sex; a male
南北	nán běi	十	north and south; north to south
南极	nán jí	十	south pole
难得	nán dé	又	seldom; rare; hard to come by
难以	nán yǐ	又	hard to (predict, imagine etc)
脑子	nǎo zi	⺼	brains; mind
内在	nèi zài	入	inner; internal; intrinsic
能量	néng liàng	⺼	energy; capabilities
年度	nián dù	干	year (e.g. school year, fiscal year); annual
年龄	nián líng	干	(a person's) age
年前	nián qián	干	by the end of the year; at the end of the year; shortly before New Year
牛仔裤	niú zǎi kù	牛	jeans
农产品	nóng chǎn pǐn	冖	agricultural produce
女性	nǚ xìng	女	woman; the female sex
暖	nuǎn	日	old variant of 暖
偶尔	ǒu ěr	亻	occasionally; once in a while; sometimes
偶然	ǒu rán	亻	incidentally; occasional; occasionally
偶像	ǒu xiàng	亻	idol
拍摄	pāi shè	扌	to take (a picture); to shoot (a film)
排除	pái chú	扌	to eliminate; to remove; to exclude
旁	páng	方	one side; other; different
陪	péi	阝	to accompany; to keep sb company; to assist
赔	péi	贝	to compensate for loss; to indemnify; to suffer a financial loss
赔偿	péi cháng	贝	to compensate
配备	pèi bèi	酉	to allocate; to provide; to outfit with
配套	pèi tào	酉	to form a complete set; compatible; matching
喷	pēn	口	to puff; to spout; to spray
盆	pén	皿	basin; flower pot; unit of volume equal to 12 斗 and 8 升, approx 128 liters
披	pī	扌	to drape over one's shoulders; to open; to unroll
皮肤	pí fū	皮	skin
皮鞋	pí xié	皮	leather shoes
脾气	pí qi	⺼	character; temperament; disposition
匹	pī	匸	mate; one of a pair
骗	piàn	马	to cheat; to swindle; to deceive
骗子	piàn zi	马	swindler; a cheat
拼	pīn	扌	to piece together; to join together; to stake all
频道	pín dào	页	frequency; (television) channel
频繁	pín fán	页	frequently; often
品	pǐn	口	(bound form) article; commodity; product; goods; (bound form) grade; rank; kind; type; variety
品种	pǐn zhǒng	口	breed; variety
平坦	píng tǎn	广	level; even; smooth
平原	píng yuán	广	field; plain
评估	píng gū	讠	to evaluate; to assess; assessment
评论	píng lùn	讠	to comment on; to discuss; comment
凭	píng	几	variant of 凭
泼	pō	氵	to splash; to spill; rough and coarse
葡萄	pú tao	艹	grape
葡萄酒	pú tao jiǔ	艹	(grape) wine
期望	qī wàng	月	to have expectations; to earnestly hope; expectation
齐全	qí quán	齐	complete; comprehensive
其	qí	八	his; her; its
启动	qǐ dòng	口	to start (a machine); (fig.) to set in motion; to launch (an operation)
启发	qǐ fā	口	to enlighten; to explain (a text etc); to stimulate (a mental attitude)
启事	qǐ shì	口	announcement (written, on billboard, letter, newspaper or website); to post information; a notice
起到	qǐ dào	走	(in an expression of the form 起到…用) to have (a (motivating etc) effect); to play (a (stabilizing etc) role)
起码	qǐ mǎ	走	at the minimum; at the very least
气体	qì tǐ	气	gas (i.e. gaseous substance)
气象	qì xiàng	气	meteorological feature; meteorology; atmosphere
签	qiān	⺮	to sign one's name; to write brief comments on a document; inscribed bamboo stick (variant of 签)
签订	qiān dìng	⺮	to agree to and sign (a treaty etc)
签名	qiān míng	⺮	to sign (one's name with a pen etc); to autograph; signature
签约	qiān yuē	⺮	to sign a contract or agreement
签证	qiān zhèng	⺮	visa; to issue a visa
签字	qiān zì	⺮	to sign (one's name); signature
前景	qián jǐng	刂	foreground; vista; (future) prospects
前提	qián tí	刂	premise; precondition; prerequisite
欠	qiàn	欠	to owe; to lack; (literary) to be deficient in
枪	qiāng	木	gun; firearm; rifle
强度	qiáng dù	弓	strength; intensity
强迫	qiǎng pò	弓	to compel; to force
墙壁	qiáng bì	土	wall
抢	qiāng	扌	(literary) to knock against (esp. to knock one's head on the ground in grief or rage); opposite in direction; contrary
抢救	qiǎng jiù	扌	to rescue
悄悄	qiāo qiāo	忄	quiet; making little or no noise; surreptitious; stealthy; anxious; worried
敲	qiāo	攴	to hit; to strike; to tap
敲门	qiāo mén	攴	to knock on a door
瞧	qiáo	目	to look at; to see; to see (a doctor)
琴	qín	王	guqin 琴 (a type of zither); musical instrument in general
勤奋	qín fèn	力	hardworking; diligent
青	qīng	青	green; blue; black
清晨	qīng chén	氵	early morning
清理	qīng lǐ	氵	to clear up; to tidy up; to dispose of
情节	qíng jié	忄	circumstances; plot; storyline
情形	qíng xing	忄	circumstances; situation
晴朗	qíng lǎng	日	sunny and cloudless
区域	qū yù	匸	area; region; district
全都	quán dōu	入	all; without exception
全世界	quán shì jiè	入	worldwide; entire world
泉	quán	水	spring (small stream); mouth of a spring; coin (archaic)
劝	quàn	力	to advise; to urge; to try to persuade
缺乏	quē fá	缶	to lack; to be short of
确立	què lì	石	to establish; to institute
群体	qún tǐ	羊	community; colony
群众	qún zhòng	羊	mass; multitude; the masses
染	rǎn	木	to dye; to catch (a disease); to acquire (bad habits etc)
绕	rào	纟	to wind; to coil (thread); to rotate around
热量	rè liàng	灬	heat; quantity of heat; calorific value
热门	rè mén	灬	popular; hot; in vogue
人间	rén jiān	人	the human world; the earth
人力	rén lì	人	manpower; labor power
人士	rén shì	人	person; figure; public figure
人物	rén wù	人	person; personage; figure (esp. sb of importance); character (in a play, novel etc); figure painting (as a genre of traditional Chinese painting)
忍	rěn	心	to bear; to endure; to tolerate
忍不住	rěn bu zhù	心	cannot help; unable to bear
忍受	rěn shòu	心	to bear; to endure
认	rèn	讠	to recognize; to know; to admit
认定	rèn dìng	讠	to maintain (that sth is true); to determine (a fact); determination (of an amount)
扔	rēng	扌	to throw; to throw away
仍旧	réng jiù	亻	still (remaining); to remain (the same); yet
如此	rú cǐ	女	like this; so; such
如同	rú tóng	女	like; as
如下	rú xià	女	as follows
入门	rù mén	入	entrance door; to enter a door; introduction (to a subject)
软	ruǎn	车	soft; flexible
软件	ruǎn jiàn	车	(computer) software
洒	sǎ	氵	to sprinkle; to spray; to spill
散文	sǎn wén	攵	prose; essay
杀	shā	木	to kill; to murder; to attack
杀毒	shā dú	木	to disinfect; (computing) to destroy a computer virus
沙漠	shā mò	氵	desert
傻	shǎ	亻	foolish
山区	shān qū	山	mountain area
扇	shān	户	to fan; to slap sb on the face
扇子	shàn zi	户	fan
商标	shāng biāo	口	trademark; logo
上级	shàng jí	一	higher authorities; superiors
上下	shàng xià	一	up and down; top and bottom; old and young
上涨	shàng zhǎng	一	to rise; to go up
稍	shāo	禾	somewhat; a little
稍微	shāo wēi	禾	a little bit
蛇	shé	虫	variant of 蛇
舍不得	shě bu de	舌	to hate to do sth; to hate to part with; to begrudge
舍得	shě de	舌	to be willing to part with sth
设想	shè xiǎng	讠	to imagine; to assume; to envisage
社	shè	礻	(bound form) society; organization; agency; (old) god of the land
社区	shè qū	礻	community; neighborhood
射	shè	寸	old variant of 射
射击	shè jī	寸	to shoot; to fire (a gun)
摄像	shè xiàng	扌	to videotape
摄像机	shè xiàng jī	扌	video camera
摄影	shè yǐng	扌	to take a photograph; photography; to shoot (a movie)
摄影师	shè yǐng shī	扌	photographer; cameraman
伸	shēn	亻	to stretch; to extend
深处	shēn chù	氵	abyss; depths; deepest or most distant part
深度	shēn dù	氵	depth; (of a speech etc) profundity; advanced stage of development
神	shén	礻	deity; soul; spirit
神经	shén jīng	礻	nerve; mental state; (coll.) unhinged
神奇	shén qí	礻	magical; mystical; miraculous
神情	shén qíng	礻	look; expression
升高	shēng gāo	十	to raise; to ascend
生成	shēng chéng	生	to generate; to produce; to form; to be formed; to come into being; to be born with; to be blessed with
声	shēng	士	sound; voice; tone
胜负	shèng fù	⺼	victory or defeat; the outcome of a battle
剩	shèng	刂	to remain; to be left; to have as remainder
剩下	shèng xià	刂	to remain; to be left over
失误	shī wù	大	lapse; mistake; to make a mistake
师傅	shī fu	巾	master; qualified worker; respectful form of address for older men
诗歌	shī gē	讠	poem
十足	shí zú	十	ample; complete; hundred percent
时常	shí cháng	日	often; frequently
时光	shí guāng	日	time; era; period of time
时机	shí jī	日	opportunity; opportune moment
时事	shí shì	日	current trends; the present situation; how things are going
实惠	shí huì	宀	tangible benefit; material advantages; cheap
使得	shǐ de	亻	usable; workable; feasible
示范	shì fàn	示	to demonstrate; to show how to do sth; demonstration
式	shì	弋	type; form; pattern
势力	shì li	力	power; influence; a force (military, political etc)
视频	shì pín	见	video
视为	shì wéi	见	to view as; to see as; to consider to be
试图	shì tú	讠	to attempt; to try
拾	shè	扌	to ascend in light steps
收购	shōu gòu	攵	to purchase (from various places); to acquire (a company)
收集	shōu jí	攵	to gather; to collect
收拾	shōu shi	攵	to put in order; to tidy up; to pack
手段	shǒu duàn	手	method; means (of doing sth); strategy
手法	shǒu fǎ	手	technique; trick; skill
寿司	shòu sī	寸	sushi
受灾	shòu zāi	又	disaster-stricken; to be hit by a natural calamity
瘦	shòu	疒	thin; to lose weight; (of clothing) tight
书法	shū fǎ	丨	calligraphy; handwriting; penmanship
书柜	shū guì	丨	bookcase
书桌	shū zhuō	丨	desk
输出	shū chū	车	to export; to output
蔬菜	shū cài	艹	vegetables
熟悉	shú xī	灬	to be familiar with; to know well
鼠	shǔ	鼠	(bound form) rat; mouse
鼠标	shǔ biāo	鼠	mouse (computing)
数目	shù mù	攵	amount; number
摔	shuāi	扌	to throw down; to fall; to drop and break
摔倒	shuāi dǎo	扌	to fall down; to slip and fall; to throw sb to the ground
双手	shuāng shǒu	又	both hands
水产品	shuǐ chǎn pǐn	水	aquatic products (including fish, crabs, seaweed etc)
水分	shuǐ fèn	水	moisture content; (fig.) overstatement; padding
水库	shuǐ kù	水	reservoir
水灾	shuǐ zāi	水	flood; flood damage
睡眠	shuì mián	目	sleep; to sleep; (computing) to enter sleep mode
说法	shuō fǎ	讠	to expound Buddhist teachings
硕士	shuò shì	石	master's degree; person who has a master's degree; learned person
私人	sī rén	禾	private; personal; interpersonal
思维	sī wéi	心	(line of) thought; thinking
四周	sì zhōu	囗	all around
搜	sōu	扌	to search
搜索	sōu suǒ	扌	to search (a place); to search (a database); to search for (sth)
宿舍	sù shè	宀	dormitory; dorm room; living quarters
酸甜苦辣	suān tián kǔ là	酉	sour, sweet, bitter and spicy hot; fig. the joys and sorrows of life
随后	suí hòu	阝	soon after
随意	suí yì	阝	as one wishes; according to one's wishes; at will
随着	suí zhe	阝	along with; in the wake of; following
岁月	suì yuè	山	years; time
碎	suì	石	(transitive or intransitive verb) to break into pieces; to shatter; to crumble; broken; fragmentary; scattered; garrulous
损害	sǔn hài	扌	harm; to damage; to impair
损失	sǔn shī	扌	loss; damage; to lose
所在	suǒ zài	户	place; location; (after a noun) place where it is located
锁	suǒ	钅	to lock; to lock up; a lock
台风	tái fēng	口	stage presence, poise
抬	tái	扌	to lift; to raise; (of two or more persons) to carry
抬头	tái tóu	扌	to raise one's head; to gain ground; account name, or space for writing the name on checks, bills etc
太空	tài kōng	大	outer space
逃	táo	辶	to escape; to run away; to flee
逃跑	táo pǎo	辶	to flee from sth; to run away; to escape
逃走	táo zǒu	辶	to escape; to flee; to run away
桃	táo	木	peach
桃花	táo huā	木	peach blossom; (fig.) love affair
桃树	táo shù	木	peach tree
讨厌	tǎo yàn	讠	to dislike; to loathe; disagreeable
特定	tè dìng	牛	special; specific; designated
特性	tè xìng	牛	property; characteristic
特有	tè yǒu	牛	specific (to); characteristic (of); distinctive
提倡	tí chàng	扌	to promote; to advocate
提起	tí qǐ	扌	to mention; to speak of; to lift
提示	tí shì	扌	to point out; to remind (sb of sth); to suggest
题材	tí cái	页	subject matter
体积	tǐ jī	亻	volume; bulk
体力	tǐ lì	亻	physical strength; physical power
天才	tiān cái	大	talent; gift; genius
天然气	tiān rán qì	大	natural gas
天文	tiān wén	大	astronomy
厅	tīng	厂	(reception) hall; living room; office
停留	tíng liú	亻	to stay somewhere temporarily; to stop over
通用	tōng yòng	辶	to use anywhere, anytime (card, ticket etc); to be used by everyone (language, textbook etc); (of two or more things) interchangeable
偷	tōu	亻	to steal; to pilfer; to snatch
偷偷	tōu tōu	亻	stealthily; secretly; covertly
突破	tū pò	穴	to break through; to make a breakthrough; to surmount (an obstacle)
土豆	tǔ dòu	土	potato; (Tw) peanut
吐	tǔ	口	to spit; to send out (silk from a silkworm, bolls from cotton flowers etc); to say
兔	tù	儿	variant of 兔
团长	tuán zhǎng	囗	regimental command; head of a delegation; group buy organizer; group-buying coordinator
推行	tuī xíng	扌	to put into effect; to carry out
脱离	tuō lí	⺼	to separate oneself from; to break away from; diastasis (medicine)
外界	wài jiè	夕	the outside world; external
完了	wán le	宀	to be finished; to be done for; ruined
微博	wēi bó	彳	microblogging; microblog
围绕	wéi rào	囗	to revolve around; to center on (an issue)
违法	wéi fǎ	辶	illegal; to break the law
违反	wéi fǎn	辶	to violate (a law)
违规	wéi guī	辶	to violate the rules
唯一	wéi yī	口	only; sole
委托	wěi tuō	女	to entrust; to trust; to commission
卫星	wèi xīng	乛	satellite; moon
为难	wéi nán	丶	to feel embarrassed or awkward; to make things difficult (for someone); to find things difficult (to do or manage)
为期	wéi qī	丶	(to be done) by (a certain date); lasting (a certain time)
为止	wéi zhǐ	丶	until; (used in combination with words like 到 or 至 in constructs of the form 到...到...为止)
为主	wéi zhǔ	丶	to rely mainly on; to attach most importance to
胃	wèi	⺼	stomach
慰问	wèi wèn	心	to express sympathy, greetings, consolation etc
温和	wēn hé	氵	mild; gentle; moderate
文艺	wén yì	文	literature and art
卧室	wò shì	臣	bedroom
握	wò	扌	to hold; to grasp; to clench (one's fist); (bound form) to have in one's control
污染	wū rǎn	氵	to pollute; to contaminate (lit. and fig.)
污水	wū shuǐ	氵	sewage
屋	wū	尸	(bound form) house; (bound form) room
无奈	wú nài	无	to have no alternative; frustrated; exasperated
无疑	wú yí	无	undoubtedly; without doubt; for sure
舞	wǔ	舛	to dance; to wield; to brandish
物价	wù jià	牛	(commodity) prices
物业	wù yè	牛	property; real estate; abbr. for 物业管理, property management
物质	wù zhì	牛	matter; substance; material
误解	wù jiě	讠	to misunderstand; misunderstanding
喜剧	xǐ jù	口	comedy
戏	xì	戈	variant of 戏
戏剧	xì jù	戈	a drama; a play; theater; script of a play
西红柿	xī hóng shì	西	tomato
西装	xī zhuāng	西	suit; Western-style clothes
吓	hè	口	to scare; to intimidate; to threaten
先后	xiān hòu	儿	early or late; priority; in succession
先前	xiān qián	儿	before; previously
鲜艳	xiān yàn	鱼	bright-colored; gaily-colored
闲	xián	门	enclosure; (variant of 闲) idle; unoccupied
显	xiǎn	日	to make visible; to reveal; prominent
现有	xiàn yǒu	王	currently existing; currently available
现状	xiàn zhuàng	王	current situation
线索	xiàn suǒ	纟	trail; clues; thread (of a story)
献	xiàn	犬	to offer; to present; to dedicate
乡	xiāng	幺	country or countryside; native place; home village or town
乡村	xiāng cūn	幺	rustic; village; countryside
相等	xiāng děng	目	equal; equally; equivalent
相声	xiàng sheng	目	comic dialogue; sketch; crosstalk
相应	xiāng yìng	目	to correspond; answering (one another); to agree (among the part)
香肠	xiāng cháng	香	sausage
详细	xiáng xì	讠	detailed; in detail; minute
享受	xiǎng shòu	亠	to enjoy; to live it up; pleasure
向导	xiàng dǎo	口	guide
向前	xiàng qián	口	forward; onward
向上	xiàng shàng	口	upward; up; to advance
象征	xiàng zhēng	豕	emblem; symbol; token
消除	xiāo chú	氵	to eliminate; to remove
消毒	xiāo dú	氵	to disinfect; to sterilize
消防	xiāo fáng	氵	firefighting; fire control
消费者	xiāo fèi zhě	氵	consumer
消极	xiāo jí	氵	negative; passive; inactive
小偷儿	xiǎotōur5	小	Thief
歇	xiē	欠	to rest; to take a break; to stop
协议	xié yì	十	agreement; pact; protocol
协议书	xié yì shū	十	contract; protocol
斜	xié	斗	inclined; slanting; oblique
心态	xīn tài	心	attitude (of the heart); state of one's psyche; way of thinking
心疼	xīn téng	心	to love dearly; to feel sorry for sb; to regret
辛苦	xīn kǔ	辛	exhausting; hard; tough
欣赏	xīn shǎng	欠	to appreciate; to enjoy; to admire
信念	xìn niàn	亻	faith; belief; conviction
信箱	xìn xiāng	亻	mailbox; post office box
行驶	xíng shǐ	行	to travel along a route (of vehicles etc)
形态	xíng tài	彡	shape; form; pattern
性能	xìng néng	忄	function; performance; behavior
雄伟	xióng wěi	隹	grand; imposing; magnificent
熊	xióng	灬	bear; (coll.) to scold; to rebuke
休闲	xiū xián	亻	leisure; relaxation; not working
修复	xiū fù	亻	to restore; to renovate; (computing) to repair (a corrupted file etc)
修建	xiū jiàn	亻	to build; to construct
修养	xiū yǎng	亻	accomplishment; training; self-cultivation
虚心	xū xīn	虍	open-minded; humble
许可	xǔ kě	讠	to allow; to permit
选修	xuǎn xiū	辶	(at a school) to take as an elective; an elective; elective (subject)
学科	xué kē	子	subject; branch of learning; course
学位	xué wèi	子	academic degree; place in school
学者	xué zhě	子	scholar
寻求	xún qiú	彐	to seek; to look for
询问	xún wèn	讠	to inquire
押金	yā jīn	扌	deposit; down payment
鸭子	yā zi	鸟	duck; male prostitute (slang)
亚军	yà jūn	一	second place (in a sports contest); runner-up
延伸	yán shēn	廴	to extend; to spread
严厉	yán lì	一	severe; strict
严肃	yán sù	一	solemn; grave; serious
言语	yán yǔ	言	words; speech; (spoken) language
研究所	yán jiū suǒ	石	research institute; graduate studies; graduate school
眼光	yǎn guāng	目	gaze; insight; foresight
邀请	yāo qǐng	辶	to invite; invitation
摇头	yáo tóu	扌	to shake one's head
咬	yǎo	口	to bite; to nip
也好	yě hǎo	乚	that's fine; may as well; (reduplicated) regardless of whether ... or ...
业务	yè wù	一	business; professional work; service
夜间	yè jiān	夕	nighttime; evening or night (e.g. classes)
一辈子	yī bèi zi	一	(for) a lifetime
一带	yī dài	一	region; district
一旦	yī dàn	一	in case (sth happens); if; once (sth happens, then...)
一句话	yī jù huà	一	in a word; in short
一口气	yī kǒu qì	一	one breath; in one breath; at a stretch
一流	yī liú	一	top quality; front ranking
一路	yī lù	一	the whole journey; all the way; going the same way
一身	yī shēn	一	whole body; from head to toe; single person
一下子	yī xià zi	一	in a short while; all at once; all of a sudden
一向	yī xiàng	一	always (previously); a period of time in the recent past
依法	yī fǎ	亻	legal (proceedings); according to law
依旧	yī jiù	亻	as before; still
依据	yī jù	亻	according to; basis; foundation
依照	yī zhào	亻	according to; in light of
乙	yǐ	乙	second of the ten Heavenly Stems 干; second in order; letter "B" or Roman "II" in list "A, B, C", or "I, II, III" etc
以便	yǐ biàn	人	so that; so as to; in order to
以往	yǐ wǎng	人	in the past; formerly
意识	yì shí	心	consciousness; awareness; to be aware
意味着	yì wèi zhe	心	to signify; to mean; to imply
意志	yì zhì	心	will; willpower; determination
因而	yīn ér	囗	therefore; as a result; thus
饮料	yǐn liào	饣	drink; beverage
饮食	yǐn shí	饣	eating and drinking; food and drink; diet
印刷	yìn shuā	卩	to print; printing
硬	yìng	石	hard; stiff; solid; (fig.) strong; firm; resolutely; uncompromisingly
硬件	yìng jiàn	石	hardware
拥抱	yōng bào	扌	to embrace; to hug
拥有	yōng yǒu	扌	to have; to possess
用不着	yòng bu zháo	用	not need; have no use for
用户	yòng hù	用	user; consumer; subscriber
用来	yòng lái	用	to be used for
用于	yòng yú	用	to use in; to use on; to use for
优惠	yōu huì	亻	privilege; favorable (terms); preferential (treatment)
优先	yōu xiān	亻	to have priority; to take precedence
幽默	yōu mò	幺	(loanword) humor; humorous
尤其	yóu qí	尢	especially; particularly
由此	yóu cǐ	田	hereby; from this
犹豫	yóu yù	犭	to hesitate
游泳池	yóu yǒng chí	氵	swimming pool
有毒	yǒu dú	月	poisonous
有害	yǒu hài	月	destructive; harmful; damaging
有力	yǒu lì	月	powerful; forceful; vigorous
有利于	yǒu lì yú	月	to be advantageous to; to be beneficial for
有着	yǒu zhe	月	to have; to possess
友谊	yǒu yì	又	companionship; fellowship; friendship
羽毛球	yǔ máo qiú	羽	shuttlecock; badminton
羽绒服	yǔ róng fú	羽	down-filled garment
雨水	yǔ shuǐ	雨	rainwater; rainfall; rain
预备	yù bèi	页	to prepare; to make ready; preparation
预期	yù qī	页	to expect; to anticipate
元旦	Yuán dàn	儿	New Year's Day
园林	yuán lín	囗	gardens; park; landscape garden
原理	yuán lǐ	厂	principle; theory
原始	yuán shǐ	厂	first; original; primitive
原先	yuán xiān	厂	originally; original; former
原有	yuán yǒu	厂	original; former
远处	yuǎn chù	辶	distant place
怨	yuàn	心	to blame; (bound form) resentment; hatred; grudge
愿	yuàn	心	honest; prudent; variant of 愿
约束	yuē shù	纟	to restrict; to limit to; to constrain
月饼	yuè bǐng	月	mooncake (esp. for the Mid-Autumn Festival)
月球	yuè qiú	月	the moon
阅览室	yuè lǎn shì	门	reading room
运	yùn	辶	to move; to transport; to use
运行	yùn xíng	辶	to move along one's course (of celestial bodies etc); (fig.) to function; to be in operation; (of a train service etc) to operate; to run
灾	zāi	火	disaster; calamity
灾害	zāi hài	火	calamity; disaster
灾难	zāi nàn	火	disaster; catastrophe
灾区	zāi qū	火	disaster area; stricken region
再次	zài cì	冂	one more time; again; one more
再也	zài yě	冂	(not) any more
在场	zài chǎng	土	to be present; to be on the scene
在内	zài nèi	土	(included) in it; among them
暂时	zàn shí	日	temporary; provisional; for the time being
暂停	zàn tíng	日	to suspend; time-out (e.g. in sports); stoppage
糟	zāo	米	dregs; draff; pickled in wine
糟糕	zāo gāo	米	too bad; how terrible; what bad luck
早期	zǎo qī	日	early period; early phase; early stage
增	zēng	土	(bound form) to increase; to augment; to add to
增产	zēng chǎn	土	to increase production
增大	zēng dà	土	to enlarge; to amplify; to magnify
增多	zēng duō	土	to increase; to grow in number
增强	zēng qiáng	土	to increase; to strengthen
赠	zèng	贝	to give as a present; to repel; to bestow an honorary title after death (old)
赠送	zèng sòng	贝	to present as a gift
摘	zhāi	扌	to take; to borrow; to pick (flowers, fruit etc)
展览	zhǎn lǎn	尸	to put on display; to exhibit; exhibition
展示	zhǎn shì	尸	to reveal; to display; to show; to exhibit
展现	zhǎn xiàn	尸	to unfold before one's eyes; to emerge; to reveal; to display
占领	zhàn lǐng	⺊	to capture; to seize; to occupy by force
占有	zhàn yǒu	⺊	to have; to own; to hold
长度	cháng dù	长	length
长寿	cháng shòu	长	longevity; long-lived
涨	zhǎng	氵	to rise (of prices, rivers)
涨价	zhǎng jià	氵	to appreciate (in value); to increase in price
掌握	zhǎng wò	手	to grasp (often fig.); to control; to seize (initiative, opportunity, destiny)
招生	zhāo shēng	扌	to enroll new students; to get students
招手	zhāo shǒu	扌	to wave; to beckon
珍贵	zhēn guì	王	precious
珍惜	zhēn xī	王	to treasure; to value; to cherish
珍珠	zhēn zhū	王	pearl
真诚	zhēn chéng	目	sincere; genuine; true
真理	zhēn lǐ	目	truth
真相	zhēn xiàng	目	the truth about sth; the actual facts
诊断	zhěn duàn	讠	to diagnose
振动	zhèn dòng	扌	to vibrate; to shake; vibration
震惊	zhèn jīng	雨	to shock; to astonish
争议	zhēng yì	亅	controversy; dispute; to dispute
挣	zhēng	扌	used in 挣扎
挣钱	zhèng qián	扌	to make money
正版	zhèng bǎn	止	genuine; legal; see also 盗版
正规	zhèng guī	止	regular; according to standards
正如	zhèng rú	止	just as; precisely as
正义	zhèng yì	止	justice; righteousness; just
证实	zhèng shí	讠	to confirm (sth to be true); to verify
证书	zhèng shū	讠	credentials; certificate
之内	zhī nèi	丿	inside; within
之外	zhī wài	丿	outside; excluding
之下	zhī xià	丿	under; beneath; less than
之中	zhī zhōng	丿	inside; among; in the midst of (doing sth)
支出	zhī chū	支	to spend; to pay out; expenses; expenditure
支配	zhī pèi	支	to control; to dominate; to allocate
执行	zhí xíng	扌	to implement; to carry out; to execute
直线	zhí xiàn	目	straight line; sharply (rise or fall)
值班	zhí bān	亻	to work a shift; on duty
职能	zhí néng	耳	function; role
职位	zhí wèi	耳	position; post; job
职务	zhí wù	耳	post; position; job
只不过	zhǐ bu guò	口	only; merely; nothing but
只见	zhǐ jiàn	口	to see (the same thing) over and over again; to see, to one's surprise, (sth happen suddenly)
指标	zhǐ biāo	扌	(production) target; quota; index
指甲	zhǐ jia	扌	fingernail
指示	zhǐ shì	扌	to point out; to indicate; to instruct
指责	zhǐ zé	扌	to criticize; to find fault with; to denounce
至	zhì	至	to arrive; most; to
制成	zhì chéng	刂	to manufacture; to turn out (a product)
制约	zhì yuē	刂	to restrict; condition
治安	zhì ān	氵	law and order; public security
治理	zhì lǐ	氵	to govern; to administer; to manage
中毒	zhòng dú	丨	to be poisoned
中断	zhōng duàn	丨	to cut short; to break off; to discontinue
中秋节	Zhōng qiū jié	丨	the Mid-Autumn Festival on 15th of 8th lunar month
中央	zhōng yāng	丨	central; middle; center
中药	zhōng yào	丨	traditional Chinese medicine
终点	zhōng diǎn	纟	the end; end point; finishing line (in a race)
终身	zhōng shēn	纟	lifelong; all one's life; marriage
终止	zhōng zhǐ	纟	to stop; to terminate
众多	zhòng duō	人	numerous
周期	zhōu qī	口	period; cycle
竹子	zhú zi	竹	bamboo
主办	zhǔ bàn	丶	to organize; to host (a conference or sports event)
主导	zhǔ dǎo	丶	leading; dominant; prevailing
主观	zhǔ guān	丶	subjective
主管	zhǔ guǎn	丶	in charge; responsible for; person in charge
主体	zhǔ tǐ	丶	main part; bulk; body
助理	zhù lǐ	力	assistant
助手	zhù shǒu	力	assistant; helper
注册	zhù cè	氵	to register; to enroll
注射	zhù shè	氵	injection; to inject
注视	zhù shì	氵	to look attentively at; to closely watch; to gaze at
注重	zhù zhòng	氵	to pay attention to; to emphasize
祝贺	zhù hè	礻	to congratulate; congratulations
专辑	zhuān jí	一	album; record (music); special collection of printed or broadcast material
专利	zhuān lì	一	patent; sth uniquely enjoyed (or possessed etc) by a certain group of people; monopoly
转化	zhuǎn huà	车	to change; to transform; isomerization (chemistry)
转换	zhuǎn huàn	车	to change; to switch; to convert
转让	zhuǎn ràng	车	to transfer (ownership, rights etc)
转向	zhuǎn xiàng	车	to change direction; fig. to change one's stance
装饰	zhuāng shì	衣	to decorate; decoration; decorative
撞	zhuàng	扌	to knock against; to bump into; to run into
资本	zī běn	贝	capital (economics)
资产	zī chǎn	贝	property; assets
资助	zī zhù	贝	to subsidize; to provide financial aid; subsidy
仔细	zǐ xì	亻	careful; attentive; cautious; to be careful; to look out
紫	zǐ	糸	purple; violet
自豪	zì háo	自	proud (of one's achievements etc)
自杀	zì shā	自	to kill oneself; to commit suicide; to attempt suicide
自愿	zì yuàn	自	voluntary
子弹	zǐ dàn	子	bullet
总裁	zǒng cái	心	chairman; director-general (of a company etc)
总数	zǒng shù	心	total; sum; aggregate
总算	zǒng suàn	心	at long last; finally; on the whole
总体	zǒng tǐ	心	completely; totally; total
阻碍	zǔ ài	阝	to obstruct; to hinder; to block
组织	zǔ zhī	纟	to organize; organization; (biology) tissue
醉	zuì	酉	intoxicated
尊敬	zūn jìng	寸	to respect; to revere; to esteem; honorable; distinguished (used on formal occasions before a term of address)
尊重	zūn zhòng	寸	to esteem; to respect; to honor
遵守	zūn shǒu	辶	to comply with; to abide by; to respect (an agreement)
''';

const hsk6Str = '''
挨	āi	扌	in order; in sequence; close to; adjacent to
挨打	ái dǎ	扌	to take a beating; to get thrashed; to come under attack
挨着	āi zhe	扌	near
安检	ān jiǎn	宀	security check (abbr. for 安全检查); to do a security check
罢工	bà gōng	罒	a strike; to go on strike
罢了	bà le	罒	a modal particle indicating (that's all, only, nothing much)
白领	bái lǐng	白	white-collar; white-collar worker
百分点	bǎi fēn diǎn	白	percentage point
办公	bàn gōng	力	to handle official business; to work (esp. in an office)
办事处	bàn shì chù	力	office; agency
办学	bàn xué	力	to run a school
半决赛	bàn jué sài	十	semifinals
傍晚	bàng wǎn	亻	in the evening; when night falls; towards evening
保健	bǎo jiàn	亻	health protection; health care; to maintain in good health
报刊	bào kān	扌	newspapers and periodicals; the press
报考	bào kǎo	扌	to enter oneself for an examination
抱歉	bào qiàn	扌	to be sorry; to feel apologetic; sorry!
暴风雨	bào fēng yǔ	日	rainstorm; storm; tempest
暴力	bào lì	日	violence; force; violent
暴露	bào lù	日	to expose; to reveal; to lay bare
暴雨	bào yǔ	日	torrential rain; rainstorm
爆	bào	火	to explode or burst; to quick fry or quick boil
爆发	bào fā	火	to break out; to erupt; to explode
爆炸	bào zhà	火	explosion; to explode; to blow up
悲惨	bēi cǎn	心	miserable; tragic
背心	bèi xīn	⺼	sleeveless garment (vest, waistcoat, singlet, tank top etc)
背着	bēi zhe	⺼	carrying on one's back
被告	bèi gào	衤	defendant
奔跑	bēn pǎo	大	to run
本地	běn dì	木	local; this locality
本期	běn qī	木	the current period; this term (usually in finance)
本身	běn shēn	木	itself; in itself; per se
本土	běn tǔ	木	one's native country; native; local
本质	běn zhì	木	essence; nature; innate character
逼	bī	辶	variant of 逼; to compel; to pressure
笔试	bǐ shì	⺮	written examination; paper test (for an applicant)
必将	bì jiāng	心	inevitably
必修	bì xiū	心	(of an academic course) required; compulsory
闭	bì	门	to close; to stop up; to shut
边缘	biān yuán	辶	edge; fringe; verge; brink; periphery; marginal; borderline
编制	biān zhì	纟	to establish (a unit or department); staffing structure (excluding temporary and casual staff)
扁	biǎn	户	flat; (coll.) to beat (sb) up; old variant of 匾
变更	biàn gēng	又	to change; to alter; to modify
变换	biàn huàn	又	to transform; to convert; to vary
变形	biàn xíng	又	to become deformed; to change shape; to morph
便	biàn	亻	plain; informal; suitable
便是	biàn shì	亻	(emphasizes that sth is precisely or exactly as stated); precisely; exactly
遍地	biàn dì	辶	everywhere; all over
表面上	biǎo miàn shang	衣	outwardly; superficially; on the face of it
病房	bìng fáng	疒	ward (of a hospital); sickroom
病情	bìng qíng	疒	state of an illness; patient's condition
拨打	bō dǎ	扌	to call; to dial
波动	bō dòng	氵	to undulate; to fluctuate; wave motion
波浪	bō làng	氵	wave
播	bō	扌	to sow; to scatter; to spread
补考	bǔ kǎo	衤	to sit for a makeup exam; to resit an exam; makeup exam
补课	bǔ kè	衤	to make up missed lesson; to reschedule a class
补习	bǔ xí	衤	to take extra lessons in a cram school or with a private tutor
补助	bǔ zhù	衤	to subsidize; subsidy; allowance
捕	bǔ	扌	to catch; to seize; to capture
不便	bù biàn	一	inconvenient; inappropriate; unsuitable
不成	bù chéng	一	won't do; unable to; (at the end of a rhetorical question) can that be?
不见	bù jiàn	一	not to see; not to meet; to have disappeared
不仅仅	bù jǐn jǐn	一	not only; not just
不禁	bù jīn	一	can't help (doing sth); can't refrain from
不料	bù liào	一	unexpectedly; to one's surprise
不通	bù tōng	一	to be obstructed; to be blocked up; to be impassable
不再	bù zài	一	no more; no longer
不怎么	bù zěn me	一	not very; not particularly
不怎么样	bù zěn me yàng	一	not up to much; very indifferent; nothing great about it
不值	bù zhí	一	not worth
不至于	bù zhì yú	一	unlikely to go so far as to; not as bad as
布满	bù mǎn	巾	to be covered with; to be filled with
部队	bù duì	阝	army; armed forces; troops
采纳	cǎi nà	釆	to accept; to adopt
踩	cǎi	足	variant of 踩
参赛	cān sài	厶	to compete; to take part in a competition
参展	cān zhǎn	厶	to exhibit at or take part in a trade show etc
餐	cān	食	meal; to eat; classifier for meals
残疾	cán jí	歹	disabled; handicapped; deformity on a person or animal
残疾人	cán jí rén	歹	disabled person
残酷	cán kù	歹	cruel; cruelty
惨	cǎn	忄	miserable; wretched; cruel
仓库	cāng kù	人	depot; storehouse; warehouse
藏	cáng	艹	to conceal; to hide away; to harbor
操纵	cāo zòng	扌	to operate; to control; to rig
侧	cè	亻	the side; to incline towards; to lean
厕所	cè suǒ	厂	toilet; lavatory
测定	cè dìng	氵	to determine (by measuring or surveying)
策略	cè lu:è	⺮	strategy; tactics; crafty; adroit
策划	cè huà	⺮	to plot; to scheme; to bring about
层面	céng miàn	尸	aspect; facet; level (political, psychological, spiritual etc)
查出	chá chū	木	to find out; to discover
查看	chá kàn	木	to look over; to examine; to check up
差异	chā yì	工	difference; discrepancy
拆迁	chāi qiān	扌	to demolish a building and relocate the inhabitants
产量	chǎn liàng	亠	output
昌盛	chāng shèng	日	prosperous
常规	cháng guī	巾	code of conduct; conventions; common practice
常年	cháng nián	巾	all year round; for years on end; average year
厂商	chǎng shāng	厂	manufacturer; producer
场地	chǎng dì	土	space; site; place
场馆	chǎng guǎn	土	sporting venue; arena
场景	chǎng jǐng	土	scene; scenario; situation; setting
畅通	chàng tōng	日	unimpeded; free-flowing; straight path
超	chāo	走	to exceed; to overtake; to surpass
超出	chāo chū	走	to exceed; to overstep; to go too far
炒	chǎo	火	to sauté; to stir-fry; to speculate
炒股	chǎo gǔ	火	(coll.) to speculate in stocks
炒作	chǎo zuò	火	to hype; to promote (in the media)
车号	chē hào	车	vehicle number (license plate number, taxi number, bus number, train car number)
车牌	chē pái	车	license plate
车展	chē zhǎn	车	motor show
撤离	chè lí	扌	to withdraw from; to evacuate
撤销	chè xiāo	扌	to repeal; to revoke; (computing) to undo
撑	chēng	扌	to support; to prop up; to push or move with a pole
成分	chéng fèn	戈	composition; ingredient; element; component; one's social status
成品	chéng pǐn	戈	finished goods; a finished product
承诺	chéng nuò	手	to promise; to undertake to do something; commitment
城区	chéng qū	土	city district; urban area
城乡	chéng xiāng	土	city and countryside
城镇	chéng zhèn	土	town; cities and towns
持有	chí yǒu	扌	to hold (passport, views etc)
冲击	chōng jī	冫	variant of 冲击
崇拜	chóng bài	山	to worship; adoration
宠物	chǒng wù	宀	house pet
出场	chū chǎng	凵	(of a performer) to come onto the stage to perform; (of an athlete) to enter the arena to compete; (fig.) to enter the scene (e.g. a new product)
出动	chū dòng	凵	to start out on a trip; to dispatch troops
出访	chū fǎng	凵	to go and visit in an official capacity or for investigation
出路	chū lù	凵	a way out (lit. and fig.); opportunity for advancement; a way forward
出面	chū miàn	凵	to appear personally; to step in; to step forth
出名	chū míng	凵	well-known for sth; to become well known; to make one's mark
出入	chū rù	凵	to go out and come in; entrance and exit; expenditure and income
出事	chū shì	凵	to have an accident; to meet with a mishap
出台	chū tái	凵	to officially launch (a policy, program etc); to appear on stage; to appear publicly
出行	chū xíng	凵	to go out somewhere (relatively short trip); to set off on a journey (longer trip)
初等	chū děng	刀	elementary (i.e. easy)
除	chú	阝	to get rid of; to remove; to exclude
厨师	chú shī	厂	cook; chef
储存	chǔ cún	亻	stockpile; to store; to stockpile
处处	chù chù	夂	everywhere; in all respects
处长	chù zhǎng	夂	department head; section chief
传出	chuán chū	亻	to transmit outwards; to disseminate; efferent (nerve)
传媒	chuán méi	亻	media
传输	chuán shū	亻	to transmit; transmission
传言	chuán yán	亻	rumor; hearsay
船员	chuán yuán	舟	sailor; crew member
船长	chuán zhǎng	舟	captain (of a boat); skipper
船只	chuán zhī	舟	ship; boat; vessel
串	chuàn	丨	to string together; to skewer; to connect wrongly
窗口	chuāng kǒu	穴	window; opening providing restricted access (e.g. customer service window); computer operating system window
创办	chuàng bàn	刂	to establish; to found; to launch
创建	chuàng jiàn	刂	to found; to establish
创意	chuàng yì	刂	creative; creativity
此处	cǐ chù	止	this place; here (literary)
此次	cǐ cì	止	this time
此前	cǐ qián	止	before this; before then; previously
此事	cǐ shì	止	this matter
此致	cǐ zhì	止	(used at the end of a letter to introduce a polite salutation)
次数	cì shù	欠	number of times; frequency; order number (in a series)
从不	cóng bù	人	never
从没	cóng méi	人	never (in the past); never did
醋	cù	酉	vinegar; jealousy (in love rivalry)
村庄	cūn zhuāng	木	village; hamlet
错过	cuò guò	钅	to miss (train, opportunity etc)
搭	dā	扌	to put up; to build (scaffolding); to hang (clothes on a pole)
搭档	dā dàng	扌	to cooperate; partner
搭配	dā pèi	扌	to pair up; to match; to arrange in pairs
打动	dǎ dòng	扌	to move (to pity); arousing (sympathy); touching
打断	dǎ duàn	扌	to interrupt; to break off; to break (a bone)
打发	dǎ fa	扌	to dispatch sb to do sth; to make sb leave; to pass (the time)
打官司	dǎ guān si	扌	to file a lawsuit; to sue; to dispute
打牌	dǎ pái	扌	to play mahjong or cards
打印机	dǎ yìn jī	扌	printer
打造	dǎ zào	扌	to create; to build; to develop
大道	dà dào	大	main street; avenue
大街	dà jiē	大	street; main street
大力	dà lì	大	energetically; vigorously
大米	dà mǐ	大	(husked) rice
大批	dà pī	大	large quantities of
大赛	dà sài	大	grand contest
大师	dà shī	大	great master; master
大使	dà shǐ	大	ambassador; envoy
待会儿	dāi huì r	彳	in a moment; later; also pr. [dāi huǐ r] or [dāi hui r]
单打	dān dǎ	丷	singles (in sports)
担忧	dān yōu	扌	to worry; to be concerned
诞生	dàn shēng	讠	to be born
当成	dàng chéng	⺌	to consider as; to take to be
当天	dāng tiān	⺌	on that day
当作	dàng zuò	⺌	to treat as; to regard as
党	dǎng	儿	party; association; club
档	dǎng	木	(Tw) variant of 挡, gear
档案	dàng àn	木	file; record; archive
岛	dǎo	山	variant of 岛
到期	dào qī	刂	to fall due (loan etc); to expire (visa etc); to mature (investment bond etc)
盗版	dào bǎn	皿	pirated; illegal; see also 版
道教	Dào jiào	辶	Taoism; Daoism (Chinese system of beliefs)
道歉	dào qiàn	辶	to apologize
地板	dì bǎn	土	floor
地名	dì míng	土	place name; toponym
地下室	dì xià shì	土	basement; cellar
低头	dī tóu	亻	to bow the head; to yield; to give in
低温	dī wēn	亻	low temperature
滴	dī	氵	a drop; to drip
抵达	dǐ dá	扌	to arrive; to reach (a destination)
抵抗	dǐ kàng	扌	to resist; resistance
电车	diàn chē	曰	trolleybus
电动	diàn dòng	曰	electric-powered; (Tw) video game
电力	diàn lì	曰	electrical power; electricity
电器	diàn qì	曰	(electrical) appliance; device
吊	diào	口	to suspend; to hang up; to hang a person
调研	diào yán	讠	to investigate and research; research; investigation
跌	diē	足	to fall; to tumble; to trip
定价	dìng jià	宀	to set a price; to fix a price
定时	dìng shí	宀	to fix a time; fixed time; timed (of explosive etc)
定位	dìng wèi	宀	to orientate; to position; to categorize (as)
动画	dòng huà	力	animation; cartoon
都市	dū shì	阝	city; metropolis
斗争	dòu zhēng	斗	a struggle; fight; battle
毒品	dú pǐn	母	drugs; narcotics; poison
赌	dǔ	贝	to bet; to gamble
赌博	dǔ bó	贝	to gamble
渡	dù	氵	to cross; to pass through; to ferry
端	duān	立	end; extremity; item
端午节	Duān wǔ jié	立	Dragon Boat Festival (5th day of the 5th lunar month)
短片	duǎn piàn	矢	short film; video clip
队伍	duì wǔ	阝	ranks; troops; queue
对抗	duì kàng	寸	to withstand; to resist; to stand off
对外	duì wài	寸	external; foreign; pertaining to external or foreign (affairs)
蹲	dūn	足	to crouch; to squat; to stay (somewhere)
多半	duō bàn	夕	most; mostly; most likely
多方面	duō fāng miàn	夕	many-sided; in many aspects
多媒体	duō méi tǐ	夕	multimedia
夺	duó	大	to seize; to take away forcibly; to wrest control of
夺取	duó qǔ	大	to seize; to capture; to wrest control of
恩人	ēn rén	心	a benefactor; a person who has significantly helped sb else
儿科	ér kē	儿	pediatrics
发病	fā bìng	又	(of an illness) to occur; (of a person) to get sick; to fall ill; onset (of a medical condition)
发电	fā diàn	又	to generate electricity; to send a telegram
发放	fā fàng	又	to provide; to give; to grant
发怒	fā nù	又	to get angry
发起	fā qǐ	又	to originate; to initiate; to launch (an attack, an initiative etc)
发言人	fā yán rén	又	spokesperson
发炎	fā yán	又	to become inflamed; inflammation
法庭	fǎ tíng	氵	court of law
法语	Fǎ yǔ	氵	French (language)
番	fān	田	foreign (non-Chinese); barbarian; classifier for occurrences (of an event, action or speech utterance)
番茄	fān qié	田	tomato
凡是	fán shì	几	each and every; every; all
繁殖	fán zhí	糸	to breed; to reproduce; to propagate
反抗	fǎn kàng	又	to resist; to rebel
反问	fǎn wèn	又	to ask (a question) in reply; to answer a question with a question; rhetorical question
反响	fǎn xiǎng	又	repercussions; reaction; echo
犯	fàn	犭	to violate; to offend; to assault
犯规	fàn guī	犭	to break the rules; an illegality; a foul
犯罪	fàn zuì	犭	to commit a crime; crime; offense
防范	fáng fàn	阝	to be on guard; wariness; to guard against
防守	fáng shǒu	阝	to defend; to protect (against)
房价	fáng jià	户	house price; cost of housing
仿佛	fǎng fú	亻	variant of 仿佛
飞船	fēi chuán	飞	spaceship; spacecraft; dirigible
飞行员	fēi xíng yuán	飞	pilot; aviator
肺	fèi	⺼	lung
分工	fēn gōng	刀	to divide up the work; division of labor
分裂	fēn liè	刀	to split up; to divide; to break up
愤怒	fèn nù	忄	angry; indignant; wrath
风暴	fēng bào	风	storm; violent commotion; fig. crisis (e.g. revolution, uprising, financial crisis etc)
峰会	fēng huì	山	summit meeting
奉献	fèng xiàn	大	to offer respectfully; to consecrate; to dedicate
佛	fú	亻	seemingly
佛教	Fó jiào	亻	Buddhism
服	fú	月	clothes; dress; garment
浮	fú	氵	to float; superficial; floating
父女	fù nǚ	父	father and daughter
父子	fù zǐ	父	father and son
妇女	fù nǚ	女	woman
负	fù	贝	to bear; to carry (on one's back); to turn one's back on
复苏	fù sū	夊	to recover (health, economic); to resuscitate; anabiosis
副	fù	刂	secondary; auxiliary; deputy
富人	fù rén	宀	rich person; the rich
富有	fù yǒu	宀	rich; wealthy; affluent; to be rich in; to be replete with
改装	gǎi zhuāng	攵	to change one's costume; to repackage; to remodel
杆	gān	木	pole
肝	gān	⺼	liver; (slang) to put in long hours, typically late into the night, playing (a video game); (of a video game) involving a lot of repetition in order to progress; grindy
赶不上	gǎn bù shàng	走	can't keep up with; can't catch up with; cannot overtake
赶忙	gǎn máng	走	to hurry; to hasten; to make haste
赶上	gǎn shàng	走	to keep up with; to catch up with; to overtake
敢于	gǎn yú	攵	to have the courage to do sth; to dare to; bold in
感人	gǎn rén	心	touching; moving
干涉	gān shè	十	to interfere; to meddle; interference
刚好	gāng hǎo	刂	just; exactly; to happen to be
岗位	gǎng wèi	山	a post; a job
港口	gǎng kǒu	氵	port; harbor
高层	gāo céng	高	high-rise; high level; high class
高档	gāo dàng	高	superior quality; high grade; top grade
高等	gāo děng	高	high-level; higher (animals, education etc); advanced (math etc)
高峰	gāo fēng	高	peak; summit; height
高考	gāo kǎo	高	college entrance exam (especially as abbr. for 普通高等学校招生全国统一考试); (Tw) entrance exam for senior government service posts (abbr. for 公务人员高等考试)
高科技	gāo kē jì	高	high tech; high technology
高手	gāo shǒu	高	expert; past master; dab hand
稿子	gǎo zi	禾	draft of a document; script; manuscript
歌唱	gē chàng	欠	to sing
歌词	gē cí	欠	song lyric; lyrics
歌星	gē xīng	欠	singing star; famous singer
革新	gé xīn	革	to innovate; innovation
给予	jǐ yǔ	纟	(literary) to give; to accord; to render
更是	gèng shì	曰	even more (so)
工商	gōng shāng	工	industry and commerce
公	gōng	八	public; collectively owned; common
公安	gōng ān	八	(Ministry of) Public Security; public safety; public security
公鸡	gōng jī	八	cock; rooster
公众	gōng zhòng	八	public
公主	gōng zhǔ	八	princess
攻击	gōng jī	攵	to attack; to accuse; to charge
供给	gōng jǐ	亻	to furnish; to provide; supply (as in supply and demand)
宫	gōng	宀	palace; temple; castration (as corporal punishment)
巩固	gǒng gù	工	to consolidate; consolidation; to strengthen
贡献	gòng xiàn	贝	to contribute; to dedicate; to devote
构建	gòu jiàn	木	to construct (sth abstract)
姑姑	gū gu	女	paternal aunt
孤独	gū dú	子	lonely; solitary
孤儿	gū ér	子	orphan
古典	gǔ diǎn	口	classical
股	gǔ	⺼	thigh; part of a whole; portion of a sum
股东	gǔ dōng	⺼	shareholder; stockholder
股票	gǔ piào	⺼	share certificate; stock (finance)
故障	gù zhàng	攵	malfunction; breakdown; defect
顾	gù	页	to look after; to take into consideration; to attend to
刮	guā	刂	to scrape; to blow; to shave
拐	guǎi	扌	to turn (a corner etc); to kidnap; to swindle
关爱	guān ài	丷	to show concern and care for
关联	guān lián	丷	to be related; to be connected; relationship; connection
观光	guān guāng	见	to tour; sightseeing; tourism
官司	guān si	宀	lawsuit
管道	guǎn dào	⺮	tubing; pipeline; (fig.) channel
光辉	guāng huī	儿	radiance; glory; brilliant
广阔	guǎng kuò	广	wide; vast
轨道	guǐ dào	车	track (for trains etc); orbit (of a satellite); (fig.) a person's established path in life
跪	guì	足	to kneel
国产	guó chǎn	囗	domestically produced
国歌	guó gē	囗	national anthem
国会	Guó huì	囗	Parliament (UK); Congress (US); Diet (Japan)
国旗	guó qí	囗	flag (of a country)
国王	guó wáng	囗	king
果酱	guǒ jiàng	木	jam
果树	guǒ shù	木	fruit tree
过渡	guò dù	辶	to cross over (by ferry); transition; interim
过后	guò hòu	辶	after the event
过时	guò shí	辶	old-fashioned; out of date; to be later than the time stipulated or agreed upon
海报	hǎi bào	氵	poster; playbill; notice
海底	hǎi dǐ	氵	seabed; seafloor; bottom of the ocean
海军	hǎi jūn	氵	navy
海浪	hǎi làng	氵	sea wave
海外	hǎi wài	氵	overseas; abroad
海湾	hǎi wān	氵	bay; gulf
海洋	hǎi yáng	氵	ocean
好不容易	hǎo bù róng yì	女	with great difficulty; very difficult
好容易	hǎo róng yì	女	(idiomatic usage) with great difficulty; to have a hard time (convincing sb, relinquishing sth etc); (literal usage) so easy
好似	hǎo sì	女	to seem; to be like
好学	hǎo xué	女	easy to learn
好转	hǎo zhuǎn	女	to improve; to take a turn for the better; improvement
合约	hé yuē	口	treaty; contract
和谐	hé xié	口	harmonious; harmony; (euphemism) to censor
核心	hé xīn	木	core; nucleus
黑夜	hēi yè	黑	night
很难说	hěn nánshuō	彳	Hard to say
狠	hěn	犭	ruthless; fierce; ferocious
横	héng	木	horizontal; across; crosswise
衡量	héng liáng	行	to weigh; to examine; to consider
宏大	hóng dà	宀	great; grand
洪水	hóng shuǐ	氵	deluge; flood
忽略	hū lu:è	心	to neglect; to overlook; to ignore
壶	hú	士	pot; classifier for bottled liquid
互动	hù dòng	二	to interact; interactive
户外	hù wài	户	outdoor
护	hù	扌	to protect
花费	huā fèi	艹	expense; cost; to spend (time or money)
花瓶	huā píng	艹	flower vase; (fig.) female employee considered to be just a pretty face (attractive but not very competent)
花生	huā shēng	艹	peanut; groundnut
化解	huà jiě	匕	to dissolve; to resolve (contradictions); to dispel (doubts)
幻想	huàn xiǎng	幺	delusion; fantasy
患者	huàn zhě	心	patient; sufferer
皇帝	huáng dì	白	emperor
回应	huí yìng	囗	to respond; response
毁	huǐ	殳	to destroy; to ruin; to defame; to slander
会见	huì jiàn	人	to meet with (sb who is paying a visit)
会长	huì zhǎng	人	president of a club, committee etc
绘画	huì huà	纟	drawing; painting
昏	hūn	日	muddle-headed; twilight; to faint
混	hún	氵	confused; dirty; to mix
混合	hùn hé	氵	to mix; to blend; hybrid
混乱	hùn luàn	氵	confusion; chaos; disorder
活跃	huó yuè	氵	active; lively; excited
火箭	huǒ jiàn	火	rocket
机动车	jī dòng chē	木	motor vehicle
机关	jī guān	木	mechanism; gear; machine-operated; office; agency; organ; organization; establishment; institution; body
机械	jī xiè	木	machine; machinery; mechanical
基督教	Jī dū jiào	土	Christianity; Christian
激情	jī qíng	氵	passion; fervor; enthusiasm
吉利	jí lì	口	auspicious; lucky; propitious
吉祥	jí xiáng	口	lucky; auspicious; propitious
极端	jí duān	木	extreme
急救	jí jiù	心	to give emergency treatment; first aid
疾病	jí bìng	疒	disease; sickness; ailment
集	jí	隹	to gather; to collect; collected works
加盟	jiā méng	力	to become a member of an alliance or union; to align; to join
茄子	qié zi	艹	eggplant (Solanum melongena L.); aubergine; brinjal
家电	jiā diàn	宀	household electric appliance; abbr. for 家用电器
家园	jiā yuán	宀	home; homeland
嘉宾	jiā bīn	口	esteemed guest; honored guest; guest (on a show)
假日	jià rì	亻	holiday; non-working day
尖	jiān	小	pointed; tapering; sharp; (of a sound) shrill; piercing; (of one's hearing, sight etc) sharp; acute; keen
监测	jiān cè	皿	to monitor
监督	jiān dū	皿	to control; to supervise; to inspect
捡	jiǎn	扌	to pick up; to collect; to gather
简介	jiǎn jiè	⺮	summary; brief introduction
剑	jiàn	刂	double-edged sword; classifier for blows of a sword
鉴定	jiàn dìng	金	to appraise; to identify; to evaluate
箭	jiàn	⺮	arrow
将军	jiāng jūn	丬	general; high-ranking military officer; to check or checkmate
讲课	jiǎng kè	讠	teach; lecture
酱	jiàng	酉	thick paste of fermented soybean; marinated in soy paste; paste
酱油	jiàng yóu	酉	soy sauce
骄傲	jiāo ào	马	pride; arrogance; conceited
焦点	jiāo diǎn	灬	focal point; focus (lit. and fig.)
脚印	jiǎo yìn	⺼	footprint
教堂	jiào táng	攵	church; chapel
教育部	Jiào yù bù	攵	Ministry of Education
接收	jiē shōu	扌	reception (of transmitted signal); to receive; to accept
揭	jiē	扌	to take the lid off; to expose; to unmask
街头	jiē tóu	行	street
节假日	jié jià rì	艹	public holiday
节能	jié néng	艹	to save energy; energy-saving
节奏	jié zòu	艹	rhythm; tempo; musical pulse
杰出	jié chū	木	outstanding; distinguished; remarkable
截止	jié zhǐ	戈	to close; to stop; to put a stop to sth
截至	jié zhì	戈	up to (a time); by (a time)
解	jiě	角	to divide; to break up; to split
解说	jiě shuō	角	to explain (verbally); to give a running commentary
界	jiè	田	(bound form) boundary; border; (bound form) realm
借鉴	jiè jiàn	亻	to draw on (others' experience); to learn from (how others do things); lesson to be learned (by observing others)
金额	jīn é	金	sum of money; monetary value
金钱	jīn qián	金	money; currency
金融	jīn róng	金	banking; finance; financial
尽	jǐn	尸	to the greatest extent; (when used before a noun of location) furthest or extreme; to be within the limits of
近日	jìn rì	辶	(in) the past few days; recently; (within) the next few days
近视	jìn shì	辶	shortsighted; nearsighted; myopia
进攻	jìn gōng	辶	to attack; to assault; to go on the offensive
惊人	jīng rén	忄	astonishing
惊喜	jīng xǐ	忄	nice surprise; to be pleasantly surprised
精	jīng	米	essence; extract; vitality
精美	jīng měi	米	delicate; fine; refinement
精品	jīng pǐn	米	quality goods; premium product; fine work (of art)
井	jǐng	二	a well; neat; orderly
景	jǐng	日	(bound form) scenery; circumstance; situation
景点	jǐng diǎn	日	tourist attraction; scenic spot
净	jìng	冫	variant of 净
纠纷	jiū fēn	纟	dispute
纠正	jiū zhèng	纟	to correct; to make right
酒水	jiǔ shuǐ	酉	beverage; drink
救命	jiù mìng	攵	to save sb's life; (interj.) Help!; Save me!
救援	jiù yuán	攵	to save; to support; to help
救助	jiù zhù	攵	to help sb in trouble; aid; assistance
就是说	jiù shì shuō	尢	in other words; that is
就算	jiù suàn	尢	(coll.) even if
剧	jù	刂	theatrical work (play, opera, TV series etc); dramatic (change, increase etc); acute
据	jù	扌	variant of 据
捐	juān	扌	to relinquish; to abandon; to contribute; to donate; (bound form) tax; levy
捐款	juān kuǎn	扌	to donate money; to contribute funds; donation
捐赠	juān zèng	扌	to contribute (as a gift); to donate; benefaction
捐助	juān zhù	扌	to donate; to offer (aid); contribution
决策	jué cè	冫	strategic decision; decision-making; policy decision
绝	jué	纟	to cut short; extinct; to disappear
绝大多数	jué dà duō shù	纟	the vast majority
觉	jiào	见	a nap; a sleep
觉悟	jué wù	见	to come to understand; to realize; consciousness
军队	jūn duì	车	armed forces; troops
军舰	jūn jiàn	车	warship; military naval vessel
军事	jūn shì	车	military affairs; (attributive) military
开创	kāi chuàng	廾	to initiate; to start; to found
开关	kāi guān	廾	power switch; gas valve; to open the city (or frontier) gate
开设	kāi shè	廾	to offer (goods or services); to open (for business etc)
开通	kāi tōng	廾	to open (a new road or railway line); to set up (a hotline); to launch (a service); to subscribe to (a members-only service)
开头	kāi tóu	廾	beginning; to start
开夜车	kāi yè chē	廾	to burn the midnight oil; to work late into the night
看得见	kàn dé jiàn	目	can see; visible
看得起	kàn de qǐ	目	to show respect for; to think highly of
看管	kān guǎn	目	to look after
看好	kān hǎo	目	to keep an eye on
看作	kàn zuò	目	to look upon as; to regard as
康复	kāng fù	广	to recuperate; to recover (health); to convalesce
抗议	kàng yì	扌	to protest; protest
考场	kǎo chǎng	耂	exam room
考题	kǎo tí	耂	exam question
科研	kē yán	禾	(scientific) research
客车	kè chē	宀	coach; bus; passenger train
肯	kěn	⺼	old variant of 肯
空军	kōng jūn	穴	air force
口试	kǒu shì	口	oral examination; oral test
扣	kòu	扌	to fasten; to button; button
酷	kù	酉	ruthless; strong (e.g. of wine); (loanword) cool
跨	kuà	足	to step across; to stride over; to straddle
快车	kuài chē	忄	express (train, bus etc)
宽阔	kuān kuò	宀	expansive; wide; width
矿	kuàng	石	mineral deposit; ore deposit; ore; a mine
阔	kuò	门	variant of 阔
啦	lā	口	(onom.) sound of singing, cheering etc; (phonetic); (dialect) to chat
来往	lái wǎng	木	to come and go; to have dealings with; to be in relation with
赖	lài	贝	to depend on; to hang on in a place; bad
栏目	lán mù	木	regular column or segment (in a publication or broadcast program); program (TV or radio)
蓝领	lán lǐng	艹	blue-collar; blue-collar worker
蓝天	lán tiān	艹	blue sky
懒	lǎn	忄	variant of 懒
牢	láo	牛	firm; sturdy; fold (for animals)
老乡	lǎo xiāng	老	fellow townsman; fellow villager; sb from the same hometown
乐曲	yuè qǔ	丿	musical composition
冷气	lěng qì	冫	air conditioning (Tw)
冷水	lěng shuǐ	冫	cold water; unboiled water; fig. not yet ready (of plans)
礼堂	lǐ táng	礻	assembly hall; auditorium
理	lǐ	王	texture; grain (of wood); inner essence
理财	lǐ cái	王	to manage wealth; to manage finances; money management
理智	lǐ zhì	王	reason; intellect; rationality
利	lì	刂	sharp; favorable; advantage
联盟	lián méng	耳	alliance; union; coalition
联赛	lián sài	耳	(sports) league; league tournament
联手	lián shǒu	耳	lit. to join hands; to act together
凉鞋	liáng xié	冫	sandal
两侧	liǎng cè	一	two sides; both sides
两手	liǎng shǒu	一	one's two hands; two prongs (of a strategy); both aspects, eventualities etc
聊	liáo	耳	to chat; to depend upon (literary); temporarily
聊天儿	liáo tiān r	耳	erhua variant of 聊天; to chat; to gossip
料	liào	斗	material; stuff; grain
裂	liè	衣	to split; to crack; to break open
灵活	líng huó	彐	flexible; nimble; agile
领取	lǐng qǔ	页	to receive; to draw; to get
领袖	lǐng xiù	页	leader
另	lìng	口	other; another; separate
流感	liú gǎn	氵	flu; influenza
留言	liú yán	田	to leave a message; to leave one's comments; message
楼道	lóu dào	木	corridor; passageway (in storied building)
楼房	lóu fáng	木	a building of two or more stories
陆军	lù jūn	阝	army; ground forces
录像	lù xiàng	彐	to videotape; to videorecord; video recording
录音机	lù yīn jī	彐	(tape) recording machine; tape recorder
路过	lù guò	足	to pass by or through
露	lòu	雨	to show; to reveal; to betray
旅店	lǚ diàn	方	inn; small hotel
绿化	lǜ huà	纟	to make green with plants; to reforest; (Internet slang) Islamization
马车	mǎ chē	马	cart; chariot; carriage
嘛	má	口	used in 吽; (Tw) (coll.) what?
埋	mái	土	to bury
馒头	mán tou	饣	steamed roll; steamed bun; steamed bread
慢车	màn chē	忄	local bus or train; slow train with many stops
盲人	máng rén	目	blind person
没收	mò shōu	氵	to confiscate; to seize
梅花	méi huā	木	plum blossom; clubs ♣ (a suit in card games); wintersweet (dialect)
美容	měi róng	羊	to improve one's appearance (using cosmetics or cosmetic surgery); to make oneself more attractive; to beautify
蒙	méng	艹	drizzle; mist
猛	měng	犭	ferocious; fierce; violent
秘书长	mì shū zhǎng	禾	secretary-general
棉	mián	木	generic term for cotton or kapok; cotton; padded or quilted with cotton
免得	miǎn de	儿	so as not to; so as to avoid
面对面	miàn duì miàn	面	face to face
面向	miàn xiàng	面	to face; to turn towards; to incline to
妙	miào	女	clever; wonderful
灭	miè	火	to extinguish or put out; to go out (of a fire etc); to exterminate or wipe out
民歌	mín gē	民	folk song
民工	mín gōng	民	migrant worker (who moved from a rural area of China to a city to find work); temporary worker enlisted on a public project
民警	mín jǐng	民	civil police; PRC police; abbr. for 人民警察
民意	mín yì	民	public opinion; popular will; public will
民主	mín zhǔ	民	democracy
名额	míng é	口	quota; number of places; place (in an institution, a group etc)
名胜	míng shèng	口	a place famous for its scenery or historical relics; scenic spot
名义	míng yì	口	name; titular; nominal
名誉	míng yù	口	fame; reputation; honor
明日	míng rì	日	tomorrow
命	mìng	口	life; fate; order or command
膜	mó	⺼	membrane; film
磨	mó	石	to rub; to grind; to polish
墨水	mò shuǐ	土	ink
母	mǔ	母	mother; elderly female relative; origin
母鸡	mǔ jī	母	hen; don't know (humorous slang mimicking Cantonese 唔知, Jyutping: m4 zi1)
母女	mǔ nǚ	母	mother and daughter; mother-daughter
母子	mǔ zǐ	母	mother and child; parent and subsidiary (companies); principal and interest
墓	mù	土	grave; tomb; mausoleum
拿走	ná zǒu	手	to take away
奶粉	nǎi fěn	女	powdered milk
奶牛	nǎi niú	女	milk cow; dairy cow
难忘	nán wàng	又	unforgettable
内地	nèi dì	入	inland; interior; hinterland
内外	nèi wài	入	inside and outside; domestic and foreign; approximately
内衣	nèi yī	入	undergarment; underwear
能否	néng fǒu	⺼	whether or not; can it or can't it; is it possible?
泥	ní	氵	mud; clay; paste
扭	niǔ	扌	to turn; to twist; to wring
排行榜	pái háng bǎng	扌	the charts (of best-sellers); table of ranking
派出	pài chū	氵	to send; to dispatch
判	pàn	刂	to judge; to sentence; to discriminate
盼望	pàn wàng	目	to hope for; to look forward to
泡	pāo	氵	puffed; swollen; spongy; small lake (esp. in place names); classifier for urine or feces
炮	bāo	火	to sauté; to fry; to dry by heating
陪同	péi tóng	阝	to accompany
配置	pèi zhì	酉	to deploy; to allocate; configuration
皮球	pí qiú	皮	ball (made of rubber, leather etc)
偏	piān	亻	to lean; to slant; oblique
贫困	pín kùn	贝	impoverished; poverty
品牌	pǐn pái	口	brand name; trademark
聘请	pìn qǐng	耳	to engage; to hire (a lawyer etc)
平凡	píng fán	广	commonplace; ordinary; mediocre
平方米	píng fāng mǐ	广	square meter
平衡	píng héng	广	balance; equilibrium
平台	píng tái	广	platform; terrace; flat-roofed building
评	píng	讠	to discuss; to comment; to criticize
评选	píng xuǎn	讠	to select on the basis of a vote or consensus
屏幕	píng mù	户	screen (TV, computer or movie)
坡	pō	土	slope; sloping; slanted
扑	pū	扌	to throw oneself at; to pounce on; to devote one's energies
铺	pù	钅	variant of 铺; store
欺负	qī fu	欠	to bully
奇妙	qí miào	大	fantastic; wonderful
企图	qǐ tú	人	to attempt; to try; attempt
起点	qǐ diǎn	走	starting point
起诉	qǐ sù	走	to sue; to bring a lawsuit against; to prosecute
气氛	qì fēn	气	atmosphere; mood
恰当	qià dàng	忄	appropriate; suitable
恰好	qià hǎo	忄	as it turns out; by lucky coincidence; (of number, time, size etc) just right
恰恰	qià qià	忄	exactly; just; precisely
牵	qiān	大	to lead along; to pull (an animal on a tether); (bound form) to involve
铅笔	qiān bǐ	钅	(lead) pencil
谦虚	qiān xū	讠	modest; self-effacing; to make modest remarks
前方	qián fāng	刂	ahead; the front
前来	qián lái	刂	to come (formal); before; previously
潜力	qián lì	氵	potential; capacity
强盗	qiáng dào	弓	to rob (with force); bandit; robber
强化	qiáng huà	弓	to strengthen; to intensify
强势	qiáng shì	弓	strong; powerful; (linguistics) emphatic
强壮	qiáng zhuàng	弓	strong; sturdy; robust
桥梁	qiáo liáng	木	bridge (lit. and fig.)
巧妙	qiǎo miào	工	ingenious; clever; ingenuity; artifice
切实	qiè shí	刀	feasible; realistic; practical
亲属	qīn shǔ	立	kin; kindred; relatives
亲眼	qīn yǎn	立	with one's own eyes; personally
侵犯	qīn fàn	亻	to infringe on; to encroach on; to violate
倾向	qīng xiàng	亻	trend; tendency; orientation
清	qīng	氵	(of water etc) clear; clean; quiet; still; pure; uncorrupted
清洁	qīng jié	氵	clean; to clean
清洁工	qīng jié gōng	氵	cleaner; janitor; garbage collector
清明节	Qīng míng jié	氵	Qingming or Pure Brightness Festival or Tomb Sweeping Day, celebration for the dead (in early April)
清洗	qīng xǐ	氵	to wash; to clean; to purge
情绪	qíng xù	忄	mood; state of mind; moodiness
求职	qiú zhí	氺	to seek employment
球拍	qiú pāi	王	racket
球星	qiú xīng	王	sports star (ball sport)
球员	qiú yuán	王	(ball sports) player; team member
区分	qū fēn	匸	to differentiate; to draw a distinction; to divide into categories
渠道	qú dào	氵	irrigation ditch; (fig.) channel; means
取款	qǔ kuǎn	又	to withdraw money from a bank
取款机	qǔ kuǎn jī	又	ATM
去掉	qù diào	厶	to get rid of; to exclude; to eliminate
全力	quán lì	入	with all one's strength; full strength; all-out (effort)
全新	quán xīn	入	all new; completely new
权	quán	木	authority; power; right
权力	quán lì	木	power; authority
券	quàn	刀	bond (esp. document split in two, with each party holding one half); contract; deed (i.e. title deeds)
缺陷	quē xiàn	缶	defect; flaw
却是	què shì	卩	nevertheless; actually; the fact is ...
让座	ràng zuò	讠	to give up one's seat for sb
热点	rè diǎn	灬	hot spot; point of special interest
热水	rè shuǐ	灬	hot water
热水器	rè shuǐ qì	灬	water heater
热线	rè xiàn	灬	hotline (communications link)
人权	rén quán	人	human rights
认同	rèn tóng	讠	to approve of; to endorse; to acknowledge
日夜	rì yè	日	day and night; around the clock
日语	Rì yǔ	日	Japanese language
融合	róng hé	鬲	a mixture; an amalgam; fusion
融入	róng rù	鬲	to blend into; to integrate; to assimilate
如	rú	女	as; as if; such as
如一	rú yī	女	consistent; the same; unvarying
乳制品	rǔ zhì pǐn	乚	dairy products
入	rù	入	to enter; to go into; to join
入学	rù xué	入	to enter a school or college; to go to school for the first time as a child
若	ruò	艹	to seem; like; as
塞	sāi	土	to stop up; to squeeze in; to stuff
赛	sài	贝	to compete; competition; match
赛场	sài chǎng	贝	racetrack; field (for athletics competition)
三明治	sān míng zhì	一	sandwich (loanword)
丧失	sàng shī	十	to lose; to forfeit
山峰	shān fēng	山	(mountain) peak
山谷	shān gǔ	山	valley; ravine
山坡	shān pō	山	hillside
伤口	shāng kǒu	亻	wound; cut
伤亡	shāng wáng	亻	casualties; injuries and deaths
伤员	shāng yuán	亻	wounded person
商城	shāng chéng	口	shopping center; department store
上班族	shàng bān zú	一	office workers (as social group)
上当	shàng dàng	一	taken in (by sb's deceit); to be fooled; to be duped
上帝	Shàng dì	一	God
上市	shàng shì	一	to hit the market (of a new product); to float (a company on the stock market)
上台	shàng tái	一	to rise to power (in politics); to go on stage (in the theater)
上演	shàng yǎn	一	to screen (a movie); to stage (a play); a screening
勺	sháo	勹	spoon; ladle; abbr. for 勺, centiliter (unit of volume)
少儿	shào ér	小	child
舌头	shé tou	舌	tongue; enemy soldier captured for the purpose of extracting information
设计师	shè jì shī	讠	designer; architect
涉及	shè jí	氵	to involve; to touch upon (a topic)
深化	shēn huà	氵	to deepen; to intensify
深深	shēn shēn	氵	deep; profound
审查	shěn chá	宀	to examine; to investigate; to censor out
升级	shēng jí	十	to go up by one grade; to be promoted; to escalate (in intensity); (computing) to upgrade
升学	shēng xué	十	to enter the next grade school
升值	shēng zhí	十	to rise in value; to appreciate
生活费	shēng huó fèi	生	cost of living; living expenses; alimony
省钱	shěng qián	目	to save money
圣诞节	Shèng dàn jié	土	Christmas time; Christmas season; Christmas
盛行	shèng xíng	皿	to be in vogue; to be popular; to be prevalent
师父	shī fu	巾	used for 师傅 (in Taiwan); master; qualified worker
师生	shī shēng	巾	teachers and students
时而	shí ér	日	occasionally; from time to time
时节	shí jié	日	season; time
时期	shí qī	日	period; phase
时时	shí shí	日	often; constantly
时装	shí zhuāng	日	fashion; fashionable clothes
实践	shí jiàn	宀	practice; to put into practice; to live up to (a promise)
食欲	shí yù	食	appetite
市民	shì mín	巾	city resident
事后	shì hòu	亅	after the event; in hindsight; in retrospect
试点	shì diǎn	讠	test point; to carry out trial; pilot scheme
适当	shì dàng	辶	suitable; appropriate
识	shí	讠	to know; knowledge; Taiwan pr. [shì]
识字	shí zì	讠	to learn to read
收藏	shōu cáng	攵	to collect (works of art, dolls, antiques etc); to put away for safekeeping; (Internet) to bookmark; a collection
收取	shōu qǔ	攵	to receive; to collect
收养	shōu yǎng	攵	to take in and care for (an elderly person, a dog etc); to adopt (a child); adoption
手续费	shǒu xù fèi	手	service charge; processing fee; commission
首次	shǒu cì	首	first; first time; for the first time
首脑	shǒu nǎo	首	head (of state); summit (meeting); leader
首席	shǒu xí	首	chief (representative, correspondent etc)
首相	shǒu xiàng	首	prime minister (of Japan or UK etc)
书房	shū fáng	丨	study (room); studio
薯片	shǔ piàn	艹	fried potato chips
薯条	shǔ tiáo	艹	french fries; french fried potatoes; chips
双打	shuāng dǎ	又	doubles (in sports)
爽	shuǎng	爻	bright; clear; crisp
水泥	shuǐ ní	水	cement
税	shuì	禾	taxes; duties
顺	shùn	页	to obey; to follow; to arrange
说明书	shuō míng shū	讠	(technical) manual; (book of) directions; synopsis (of a play or film)
说实话	shuō shí huà	讠	to speak the truth; truth to tell; frankly
司长	sī zhǎng	口	bureau chief
死亡	sǐ wáng	歹	to die; death
四处	sì chù	囗	all over the place; everywhere and all directions
寺	sì	寸	Buddhist temple; mosque; government office (old)
送礼	sòng lǐ	辶	to give a present
送行	sòng xíng	辶	to see someone off; to throw someone a send-off party
素质	sù zhì	糸	inner quality; basic essence
算了	suàn le	⺮	let it be; let it pass; forget about it
算是	suàn shì	⺮	considered to be; at last
虽	suī	虫	although; even though
岁数	suì shu	山	age (number of years old)
塔	tǎ	土	pagoda; tower; minaret
踏	tā	足	see 踏实
踏实	tā shi	足	firmly-based; steady; steadfast
台灯	tái dēng	口	desk lamp; table lamp
太阳能	tài yáng néng	大	solar energy
叹气	tàn qì	口	to sigh; to heave a sigh
探索	tàn suǒ	扌	to explore; to probe
探讨	tàn tǎo	扌	to investigate; to probe
趟	tāng	走	old variant of 趟
掏	tāo	扌	to fish out (from pocket); to scoop
特	tè	牛	special; unique; distinguished
特大	tè dà	牛	exceptionally big
特地	tè dì	牛	specially; for a special purpose
特快	tè kuài	牛	express (train, delivery etc)
特意	tè yì	牛	specially; intentionally
疼痛	téng tòng	疒	pain; (of a body part) to be painful; to be sore; to hurt; (of a person) to be in pain
踢	tī	足	to kick; to play (e.g. soccer); (slang) butch (in a lesbian relationship)
提交	tí jiāo	扌	to submit (a report etc); to refer (a problem) to sb
提升	tí shēng	扌	to promote (to a higher-ranking position); to lift; to hoist; (fig.) to elevate; to raise; to improve
天然	tiān rán	大	natural
天堂	tiān táng	大	paradise; heaven
天下	tiān xià	大	land under heaven; the whole world; the whole of China
添	tiān	氵	to add; to increase; to replenish
田	tián	田	field; farm
田径	tián jìng	田	track and field (athletics)
跳水	tiào shuǐ	足	to dive (into water); (sports) diving; to commit suicide by jumping into water
听取	tīng qǔ	口	to hear (news); to listen to
通报	tōng bào	辶	to inform; to notify; to announce
通道	tōng dào	辶	(communications) channel; thoroughfare; passage
通红	tōng hóng	辶	very red; red through and through; to blush (deep red)
通话	tōng huà	辶	to hold a conversation; to talk over the telephone; phone call
通行	tōng xíng	辶	to go through; to pass through; to be in general use
通讯	tōng xùn	辶	communications; news story; dispatch
同	tóng	口	like; same; similar
同胞	tóng bāo	口	born of the same parents; sibling; fellow citizen
同期	tóng qī	口	the corresponding time period (in a different year etc); concurrent; synchronous
同行	tóng háng	口	person of the same profession; of the same trade, occupation or industry
同一	tóng yī	口	identical; the same
铜牌	tóng pái	钅	bronze medal; bronze plaque bearing a business name or logo etc
头疼	tóu téng	大	headache
投票	tóu piào	扌	to vote; vote
透露	tòu lù	辶	to leak out; to divulge; to reveal
图书	tú shū	囗	books (in a library or bookstore)
徒弟	tú dì	彳	apprentice; disciple
途径	tú jìng	辶	way; means; channel
团队	tuán duì	囗	team
推出	tuī chū	扌	to push out; to release; to launch
退票	tuì piào	辶	to bounce (a check); to return a ticket; ticket refund
吞	tūn	口	to swallow; to take
托	tuō	扌	prop; support (for weight); rest (e.g. arm rest)
拖	tuō	扌	variant of 拖
拖鞋	tuō xié	扌	slippers; sandals; flip-flops
挖	wā	扌	to dig; to excavate; to scoop out
娃娃	wá wa	女	baby; small child; doll
哇	wā	口	Wow!; sound of a child's crying; sound of vomiting
外币	wài bì	夕	foreign currency
外部	wài bù	夕	the outside; (attributive) external; exterior; surface
外出	wài chū	夕	to go out; to go away (on a trip etc)
外观	wài guān	夕	outward appearance
外科	wài kē	夕	surgery (branch of medicine)
外来	wài lái	夕	external; foreign; outside
外头	wài tou	夕	outside; out
外衣	wài yī	夕	outer clothing; semblance; appearance
外资	wài zī	夕	foreign investment
弯曲	wān qū	弓	to bend; to curve around; curved
顽皮	wán pí	页	naughty
顽强	wán qiáng	页	tenacious; hard to defeat
王后	wáng hòu	王	queen
王子	wáng zǐ	王	prince; son of a king
网吧	wǎng bā	网	Internet café
网页	wǎng yè	网	web page
往后	wǎng hòu	彳	from now on; in the future; time to come
往来	wǎng lái	彳	dealings; contacts; to go back and forth
往年	wǎng nián	彳	in former years; in previous years
望见	wàng jiàn	月	to espy; to spot
危机	wēi jī	㔾	crisis
威胁	wēi xié	女	to threaten; to menace
微波炉	wēi bō lú	彳	microwave oven
维生素	wéi shēng sù	纟	vitamin
为此	wèi cǐ	丶	for this reason; with regards to this; in this respect
为何	wèi hé	丶	why
文娱	wén yú	文	cultural recreation; entertainment
卧铺	wò pù	臣	a bed (on a train); a couchette
乌云	wū yún	丿	black cloud
无边	wú biān	无	without boundary; not bordered
无关	wú guān	无	unrelated; having nothing to do (with sth else)
无效	wú xiào	无	not valid; ineffective; in vain
舞蹈	wǔ dǎo	舛	dance (performance art); dancing
物品	wù pǐn	牛	articles; goods
误	wù	讠	mistake; error; to miss
吸毒	xī dú	口	to take drugs
牺牲	xī shēng	牛	to sacrifice one's life; to sacrifice (sth valued); beast slaughtered as a sacrifice
洗衣粉	xǐ yī fěn	氵	laundry detergent; washing powder
戏曲	xì qǔ	戈	Chinese opera
细胞	xì bāo	纟	cell (biology)
细菌	xì jūn	纟	bacterium; germ
西班牙语	Xī bān yá yǔ	西	Spanish language
先锋	xiān fēng	儿	vanguard; pioneer; avant-garde
嫌	xián	女	to dislike; suspicion; resentment
显出	xiǎn chū	日	to express; to exhibit
险	xiǎn	阝	danger; dangerous; rugged
线路	xiàn lù	纟	(electricity) line; circuit; wire; (traffic) road; track; route
陷入	xiàn rù	阝	to sink into; to get caught up in; to land in (a predicament)
响声	xiǎng shēng	口	noise
想不到	xiǎng bu dào	心	unexpected; hard to imagine; it had not occurred to me
消耗	xiāo hào	氵	to use up; to consume
消灭	xiāo miè	氵	to put an end to; to annihilate; to cause to perish
小费	xiǎo fèi	小	tip; gratuity
小麦	xiǎo mài	小	wheat
小于	xiǎo yú	小	less than, <
晓得	xiǎo de	日	to know
笑脸	xiào liǎn	⺮	smiling face; smiley :) ☺
笑容	xiào róng	⺮	smile; smiling expression
笑声	xiào shēng	⺮	laughter
协调	xié tiáo	十	to coordinate; to harmonize; to fit together
协会	xié huì	十	an association; a society
协商	xié shāng	十	to consult with; to talk things over; agreement
协助	xié zhù	十	to provide assistance; to aid
写字楼	xiě zì lóu	冖	office building
写字台	xiě zì tái	冖	writing desk
心灵	xīn líng	心	bright; smart; quick-witted
心愿	xīn yuàn	心	cherished desire; dream; craving
心脏	xīn zàng	心	heart
心脏病	xīn zàng bìng	心	heart disease
新人	xīn rén	斤	newcomer; fresh talent; newlywed, esp. new bride
新兴	xīn xīng	斤	(of markets, industries, infectious diseases etc) rising; emerging; in the ascendant
薪水	xīn shuǐ	艹	salary; wage
信仰	xìn yǎng	亻	to believe in (a religion); firm belief; conviction
信用	xìn yòng	亻	trustworthiness; (commerce) credit; (literary) to trust and appoint
行程	xíng chéng	行	journey; course of a journey; distance traveled
形	xíng	彡	to appear; to look; form
兴旺	xīng wàng	八	prosperous; thriving; to prosper
凶	xiōng	凵	terrible; fearful
凶手	xiōng shǒu	凵	murderer; assassin
修车	xiū chē	亻	to repair a bike (car etc)
袖珍	xiù zhēn	衤	pocket-sized; pocket (book etc)
悬	xuán	心	to hang or suspend; to worry; public announcement
旋转	xuán zhuǎn	方	to rotate; to revolve; to spin
选拔	xuǎn bá	辶	to select the best
选举	xuǎn jǔ	辶	to elect; election
学会	xué huì	子	to learn; to master; institute
学员	xué yuán	子	student; member of an institution of learning; officer cadet
血管	xuè guǎn	血	vein; artery
血液	xuè yè	血	blood
循环	xún huán	彳	to cycle; to circulate; circle
压迫	yā pò	厂	to oppress; to repress; to constrict
烟花	yān huā	火	fireworks; prostitute (esp. in Yuan theater)
沿	yán	氵	along; to follow (a line, tradition etc); to carry on
沿海	yán hǎi	氵	coastal
沿着	yán zhe	氵	to go along; to follow
研发	yán fā	石	research and development; to develop
眼看	yǎn kàn	目	soon; in a moment; to look on as sth happens
演奏	yǎn zòu	氵	to perform on a musical instrument
宴会	yàn huì	宀	banquet; feast; dinner party
洋	yáng	氵	ocean; vast; foreign
仰	yǎng	亻	to face upward; to look up; to admire
养老	yǎng lǎo	丷	to provide for the elderly (family members); to enjoy a life in retirement
氧气	yǎng qì	气	oxygen
样	yàng	木	manner; pattern; way
药品	yào pǐn	艹	medicaments; medicine; drug
要不然	yào bù rán	覀	otherwise; or else; or
要好	yào hǎo	覀	to be on good terms; to be close friends; striving for self-improvement
要么	yào me	覀	or; either one or the other
要素	yào sù	覀	essential factor; key constituent
野	yě	里	old variant of 野
野生	yě shēng	里	wild; undomesticated
一次性	yī cì xìng	一	one-off (offer); one-time; single-use
一代	yī dài	一	generation
一道	yī dào	一	together
一番	yì fān	一	Some
一贯	yī guàn	一	consistent; constant; from start to finish
一路上	yī lù shàng	一	along the way; the whole way; (fig.) the whole time
一模一样	yī mú yī yàng	一	exactly the same (idiom); carbon copy; also pr. [yī mó yī yàng]
一齐	yī qí	一	at the same time; simultaneously
一时	yī shí	一	a period of time; a while; for a short while
一同	yī tóng	一	together
一行	yī xíng	一	party; delegation
医药	yī yào	匸	medical care and medicines; medicine (drug); medical
依次	yī cì	亻	in order; in succession
依赖	yī lài	亻	to depend on; to be dependent on
仪器	yí qì	亻	instrument; apparatus
仪式	yí shì	亻	ceremony
遗憾	yí hàn	辶	regret; to regret; to be sorry that
艺人	yì rén	艹	performing artist; actor
议题	yì tí	讠	topic of discussion; topic; subject
异常	yì cháng	廾	unusual; abnormal; extremely; exceptionally
意想不到	yì xiǎng bù dào	心	unexpected; previously unimagined
意愿	yì yuàn	心	aspiration; wish (for); desire
因	yīn	囗	old variant of 因
因素	yīn sù	囗	element; factor
阴谋	yīn móu	阝	to conspire; to plot; a conspiracy; a plot
阴影	yīn yǐng	阝	(lit. and fig.) shadow
音量	yīn liàng	音	loudness; volume
音像	yīn xiàng	音	audio and video; audiovisual
隐藏	yǐn cáng	阝	to hide; to conceal; to mask
隐私	yǐn sī	阝	secrets; private business; privacy
印	yìn	卩	to print; to mark; to engrave
应对	yìng duì	广	to answer; to reply; to handle; to deal with; response
应急	yìng jí	广	to respond to an emergency; to meet a contingency; (attributive) emergency
英雄	yīng xióng	艹	hero
迎来	yíng lái	辶	to welcome (a visitor or newcomer); (fig.) to usher in
影迷	yǐng mí	彡	film enthusiast; movie fan
影响力	yǐng xiǎng lì	彡	influence; impact
影星	yǐng xīng	彡	film star
用处	yòng chu	用	usefulness
用得着	yòng de zháo	用	to be able to use; useable; to have a use for; (in a question) to be necessary to
用法	yòng fǎ	用	usage
用品	yòng pǐn	用	articles for use; products; goods
用心	yòng xīn	用	motive; intention; to be diligent or attentive
优质	yōu zhì	亻	excellent quality
游人	yóu rén	氵	a tourist
游玩	yóu wán	氵	to amuse oneself; to have fun; to go sightseeing
游戏机	yóu xì jī	氵	video game machine; video game console
游行	yóu xíng	氵	to march; to parade; to demonstrate; procession; march; demonstration; to travel around; to roam
有关	yǒu guān	月	to have sth to do with; to relate to; related to
有没有	yǒu méi yǒu	月	(before a noun) Do (you, they etc) have ...?; Is there a ...?; (before a verb) Did (you, they etc) (verb, infinitive)?
有事	yǒu shì	月	to be occupied with sth; to have sth on one's mind; there is something the matter
于	yú	二	to go; to take; sentence-final interrogative particle
娱乐	yú lè	女	to entertain; to amuse; entertainment
愉快	yú kuài	忄	cheerful; cheerily; delightful
与	yú	一	variant of 欤
宇航员	yǔ háng yuán	宀	astronaut
雨衣	yǔ yī	雨	raincoat
预约	yù yuē	页	booking; reservation; to book
元素	yuán sù	儿	element (key component of sth); (chemistry) element; (math.) element (member of a set)
园	yuán	囗	land used for growing plants; site used for public recreation; abbr. for a place ending in 园, such as a botanical garden 植物园, kindergarten 幼儿园 etc
园地	yuán dì	囗	garden area
原	yuán	厂	former; original; primary
原告	yuán gào	厂	complainant; plaintiff
原谅	yuán liàng	厂	to excuse; to forgive; to pardon
圆珠笔	yuán zhū bǐ	囗	ballpoint pen
援助	yuán zhù	扌	to help; to support; to aid
缘故	yuán gù	纟	reason; cause
远方	yuǎn fāng	辶	far away; a distant location
远离	yuǎn lí	辶	to be far from; to keep away from
远远	yuǎn yuǎn	辶	distant; by far
约定	yuē dìng	纟	to agree on sth (after discussion); to conclude a bargain; to arrange
晕	yūn	日	confused; dizzy; giddy
晕车	yùn chē	日	to be carsick
允许	yǔn xǔ	儿	to permit; to allow
运作	yùn zuò	辶	to operate; operations; workings
杂	zá	木	variant of 杂
再生	zài shēng	冂	to be reborn; to regenerate; to be a second so-and-so (famous dead person)
再说	zài shuō	冂	to say again; to put off a discussion until later; moreover
遭到	zāo dào	辶	to suffer; to meet with (sth unfortunate)
遭受	zāo shòu	辶	to suffer; to sustain (loss, misfortune)
遭遇	zāo yù	辶	to meet with; to encounter; (bitter) experience
早晚	zǎo wǎn	日	morning and evening; (dialect) some time in the future; some day
增进	zēng jìn	土	to promote; to enhance; to further
增值	zēng zhí	土	to appreciate (financially); to increase in value; value-added (accountancy)
扎	zhā	扌	to prick; to run or stick (a needle etc) into; mug or jug used for serving beer (loanword from "jar")
扎实	zhā shi	扌	strong; solid; sturdy
炸	zhá	火	to deep fry; Taiwan pr. [zhà]
炸弹	zhà dàn	火	bomb
炸药	zhà yào	火	explosive (material)
债	zhài	亻	debt
占据	zhàn jù	⺊	to occupy; to hold
战场	zhàn chǎng	戈	battlefield
战略	zhàn lu:è	戈	strategy
战术	zhàn shù	戈	tactics
战友	zhàn yǒu	戈	comrade-in-arms; battle companion
站台	zhàn tái	立	platform (at a railway station); (Tw) (of an influential person) to publicly lend one's support (e.g. for an election candidate); (Tw) website
章	zhāng	立	chapter; section; clause
长短	cháng duǎn	长	length; accident; mishap; right and wrong; good and bad; merits and demerits
长假	cháng jià	长	long vacation
长久	cháng jiǔ	长	(for a) long time
长跑	cháng pǎo	长	long-distance running
长远	cháng yuǎn	长	long-term; long-range
掌声	zhǎng shēng	手	applause
账	zhàng	贝	account; bill; debt
账户	zhàng hù	贝	bank account; online account
障碍	zhàng ài	阝	barrier; obstruction; hindrance
招	zhāo	扌	to recruit; to provoke; to beckon
招聘	zhāo pìn	扌	to invite applications for a job; to recruit
照样	zhào yàng	灬	as before; (same) as usual; in the same manner
照耀	zhào yào	灬	to shine; to illuminate
哲学	zhé xué	口	philosophy
这就是说	zhè jiù shì shuō	辶	in other words; that is to say
镇	zhèn	钅	to press down; to calm; to subdue
争夺	zhēng duó	亅	to fight over; to contest; to vie over
整顿	zhěng dùn	攵	to tidy up; to reorganize; to consolidate
整治	zhěng zhì	攵	to bring under control; to regulate; to restore to good condition
正当	zhèng dāng	止	timely; just (when needed)
政策	zhèng cè	攵	policy
政党	zhèng dǎng	攵	political party
政权	zhèng quán	攵	regime; political power
症状	zhèng zhuàng	疒	symptom (of an illness)
之类	zhī lèi	丿	and so on; and such
支撑	zhī chēng	支	to prop up; to support; strut
支援	zhī yuán	支	to provide assistance; to support; to back
枝	zhī	木	branch; classifier for sticks, rods, pencils etc
知名	zhī míng	矢	well-known; famous
织	zhī	纟	to weave
直升机	zhí shēng jī	目	helicopter
职责	zhí zé	耳	duty; responsibility; obligation
止	zhǐ	止	to stop; to prohibit; until
只得	zhǐ dé	口	to have no alternative but to; to be obliged to
只顾	zhǐ gù	口	solely preoccupied (with one thing); engrossed; focusing (on sth)
只管	zhǐ guǎn	口	solely engrossed in one thing; just (one thing, no need to worry about the rest); simply
指定	zhǐ dìng	扌	to appoint; to assign; to indicate clearly and with certainty
指数	zhǐ shù	扌	(numerical, statistical) index; (math.) exponent; index
指头	zhǐ tou	扌	finger; toe
指着	zhǐzhe	扌	Poke
至于	zhì yú	至	as for; as to; to go so far as to
治病	zhì bìng	氵	to treat an illness
智慧	zhì huì	日	wisdom; knowledge; intelligent
中等	zhōng děng	丨	medium
中华	Zhōng huá	丨	China (alternate formal name)
中期	zhōng qī	丨	middle (of a period of time); medium-term (plan, forecast etc)
中外	zhōng wài	丨	Sino-foreign; Chinese-foreign; home and abroad
忠心	zhōng xīn	心	good faith; devotion; loyalty
钟头	zhōng tóu	钅	hour
肿	zhǒng	⺼	to swell; swelling; swollen
种种	zhǒng zhǒng	禾	all kinds of
重建	chóng jiàn	里	to rebuild; to reestablish; reconstruction
重组	chóng zǔ	里	to reorganize; to recombine; to restructure
粥	yù	米	used in 荤粥
珠宝	zhū bǎo	王	pearls; jewels; precious stones
诸位	zhū wèi	讠	(pron) everyone; Ladies and Gentlemen; Sirs
主持人	zhǔ chí rén	丶	TV or radio presenter; host; anchor
主角	zhǔ jué	丶	leading role; lead; protagonist
主流	zhǔ liú	丶	main stream (of a river); fig. the essential point; main viewpoint of a matter
煮	zhǔ	灬	variant of 煮
住宅	zhù zhái	亻	residence; dwelling; abode
驻	zhù	马	to halt; to stay; to be stationed (of troops, diplomats etc)
柱子	zhù zi	木	pillar
祝愿	zhù yuàn	礻	to wish
专用	zhuān yòng	一	special; dedicated
赚	zhuàn	贝	to earn; to make a profit
赚钱	zhuàn qián	贝	to earn money; moneymaking
装备	zhuāng bèi	衣	equipment; to equip; to outfit
壮观	zhuàng guān	士	spectacular; magnificent sight
追究	zhuī jiū	辶	to investigate; to look into
捉	zhuō	扌	to clutch; to grab; to capture
咨询	zī xún	口	to consult; to seek advice; consultation
自来水	zì lái shuǐ	自	running water; tap water
自我	zì wǒ	自	self-; ego (psychology)
自学	zì xué	自	self-study; to study on one's own
自言自语	zì yán zì yǔ	自	to talk to oneself; to think aloud; to soliloquize
自在	zì zai	自	comfortable; at ease
宗教	zōng jiào	宀	religion
总部	zǒng bù	心	general headquarters
总监	zǒng jiān	心	head; director (of an organizational unit); (police) commissioner
总经理	zǒng jīng lǐ	心	general manager; CEO
总量	zǒng liàng	心	total; overall amount
走私	zǒu sī	走	to smuggle; to have an illicit affair
奏	zòu	大	to play music; to achieve; to present a memorial to the emperor (old)
租金	zū jīn	禾	rent
足	jù	足	excessive
足以	zú yǐ	足	sufficient to...; so much so that; so that
族	zú	方	race; nationality; ethnicity
祖父	zǔ fù	礻	father's father; paternal grandfather
祖国	zǔ guó	礻	motherland
祖母	zǔ mǔ	礻	father's mother; paternal grandmother
钻	zuàn	钅	variant of 钻
最佳	zuì jiā	曰	optimum; optimal; peak
最终	zuì zhōng	曰	final; ultimate
罪	zuì	罒	guilt; crime; fault
罪恶	zuì è	罒	crime; evil; sin
作	zuō	亻	worker; workshop; (slang) troublesome
作废	zuò fèi	亻	to become invalid; to cancel; to delete
作战	zuò zhàn	亻	combat; to fight
座谈会	zuò tán huì	广	conference; symposium; rap session
''';

const hsk79Str = '''
阿拉伯语	Ā lā bó yǔ	阝	Arabic (language)
呵护	hē hù	口	to bless; to cherish; to take good care of
哎	āi	口	hey!; (interjection used to attract attention or to express surprise or disapprobation)
哎呀	āi yā	口	interjection of wonder, shock or admiration
哀求	āi qiú	口	to entreat; to implore; to plead
唉	āi	口	interjection or grunt of agreement or recognition (e.g. yes, it's me!); to sigh
挨家挨户	āi jiā āi hù	扌	to go from house to house
癌	ái	疒	cancer; carcinoma; also pr. [yán]
癌症	ái zhèng	疒	cancer
艾滋病	ài zī bìng	艹	AIDS (loanword)
爱不释手	ài bù shì shǒu	爫	(idiom) to like sth so much that one is reluctant to put it down; to find sth utterly irresistible
爱理不理	ài lǐ bù lǐ	爫	(idiom) standoffish; indifferent
爱面子	ài miàn zi	爫	to like to look good in the eyes of others; sensitive about how one is regarded by others; proud
爱惜	ài xī	爫	to cherish; to treasure; to use sparingly
碍事	ài shì	石	to be in the way; to be a hindrance; (usu. in the negative) to be of consequence; to matter
安定	ān dìng	宀	stable; calm; settled; to stabilize; Valium; diazepam
安抚	ān fǔ	宀	to placate; to pacify; to appease
安眠药	ān mián yào	宀	sleeping pill
安宁	ān níng	宀	peaceful; tranquil; calm
安稳	ān wěn	宀	steady; stable; sedate; calm; (of sleep) sound; (of a transition) smooth
安心	ān xīn	宀	at ease; to feel relieved; to set one's mind at rest
安逸	ān yì	宀	easy and comfortable; easy
按键	àn jiàn	扌	button or key (on a device); keystroke; to press a button
按理说	àn lǐ shuō	扌	it is reasonable to say that...
按说	àn shuō	扌	in the ordinary course of events; ordinarily; normally
案件	àn jiàn	木	case; instance
暗地里	àn dì li	日	secretly; inwardly; on the sly
暗杀	àn shā	日	to assassinate
暗中	àn zhōng	日	in the dark; in secret; on the sly
昂贵	áng guì	日	expensive; costly
凹	āo	凵	depressed; sunken; indented
熬	āo	灬	to boil; to simmer
熬夜	áo yè	灬	to stay up late or all night
傲	ào	亻	proud; arrogant; to despise
傲慢	ào màn	亻	arrogant; haughty
奥秘	ào mì	大	secret; mystery
奥运会	Aò yùn huì	大	abbr. for 奥林匹克运动会; Olympic Games; the Olympics
八卦	bā guà	八	the eight divinatory trigrams of the Book of Changes 易经; gossip; gossipy
扒	bā	扌	to peel; to skin; to tear
芭蕾	bā lěi	艹	ballet (loanword)
把柄	bǎ bǐng	扌	handle; (fig.) information that can be used against sb
把关	bǎ guān	扌	to guard a pass; to check on sth
把手	bǎ shǒu	扌	to shake hands
靶子	bǎ zi	革	target
坝	bà	土	dam; dike; embankment
霸占	bà zhàn	雨	to occupy by force; to seize; to dominate
巴不得	bā bu de	巳	(coll.) to be eager for; to long for; to look forward to
罢免	bà miǎn	罒	to remove sb from their post; to dismiss
罢休	bà xiū	罒	to give up; to abandon (a goal etc); to let sth go
掰	bāi	手	to break off or break open sth with one's hands; (fig.) to break off (a relationship)
白白	bái bái	白	in vain; to no purpose; for nothing
百分比	bǎi fēn bǐ	白	percentage
百合	bǎi hé	白	lily
百科全书	bǎi kē quán shū	白	encyclopedia
柏树	bǎi shù	木	cypress tree; Taiwan pr. [bó shù]
摆放	bǎi fàng	扌	to set up; to arrange; to lay out
摆平	bǎi píng	扌	to be fair; to be impartial; to settle (a matter etc)
摆设	bǎi shè	扌	to set out; to display; to furnish (a room or house)
拜会	bài huì	手	(often used in the context of diplomacy) to meet with; to pay a visit to; to call on
拜见	bài jiàn	手	to pay a formal visit; to call to pay respects; to meet one's senior or superior
拜年	bài nián	手	to pay a New Year call; to wish sb a Happy New Year
拜托	bài tuō	手	to request sb to do sth; please!
扳	bān	扌	to pull; to turn (sth) around; to turn around (a situation)
颁布	bān bù	页	to issue; to proclaim; to enact (laws, decrees etc)
颁发	bān fā	页	to issue; to promulgate; to award
颁奖	bān jiǎng	页	to confer an award
斑点	bān diǎn	文	spot; stain; speckle
搬迁	bān qiān	扌	to move; to relocate; removal
板块	bǎn kuài	木	slab; (geology) tectonic plate; (fig.) sector (of the stock market or of industry)
办不到	bàn bu dào	力	impossible; can't be done; no can do
半边天	bàn biān tiān	十	half the sky; women of the new society; womenfolk
半场	bàn chǎng	十	half of a game or contest; half-court
半岛	bàn dǎo	十	peninsula
半路	bàn lù	十	halfway; midway; on the way
半数	bàn shù	十	half the number; half
半途而废	bàn tú ér fèi	十	to give up halfway (idiom); leave sth unfinished
半信半疑	bàn xìn bàn yí	十	half doubting; dubious; skeptical
半真半假	bàn zhēn bàn jiǎ	十	(idiom) half true and half false
伴	bàn	亻	partner; companion; comrade; associate; to accompany
伴侣	bàn lǚ	亻	companion; mate; partner
伴随	bàn suí	亻	to accompany; to follow; to occur together with
伴奏	bàn zòu	亻	to accompany (musically)
拌	bàn	扌	to mix; to mix in; to toss (a salad)
扮	bàn	扌	to disguise oneself as; to dress up; to play (a role)
帮手	bāng shǒu	巾	helper; assistant
绑	bǎng	纟	to tie; bind or fasten together; to kidnap
绑架	bǎng jià	纟	to kidnap; to abduct; to hijack
榜样	bǎng yàng	木	example; model
棒球	bàng qiú	木	baseball
磅	bàng	石	scale (instrument for weighing); to weigh; (loanword) pound (unit of weight, about 454 grams)
包袱	bāo fu	勹	wrapping cloth; a bundle wrapped in cloth; load
包容	bāo róng	勹	to pardon; to forgive; to show tolerance
包扎	bāo zā	勹	variant of 包扎
煲	bāo	火	to cook slowly over a low flame; pot; saucepan
宝藏	bǎo zàng	宀	precious mineral deposits; hidden treasure; (fig.) treasure
宝库	bǎo kù	宀	treasure-house; treasury; treasure-trove (often fig., book of treasured wisdom)
饱和	bǎo hé	饣	saturated; filled to capacity
饱满	bǎo mǎn	饣	full; plump
保管	bǎo guǎn	亻	to hold in safekeeping; to have in one's care; to guarantee
保姆	bǎo mǔ	亻	nanny; housekeeper
保暖	bǎo nuǎn	亻	to keep warm
保鲜	bǎo xiān	亻	to keep fresh
保修	bǎo xiū	亻	to promise to keep sth in good repair; guarantee; warranty
保佑	bǎo yòu	亻	to bless and protect; blessing
保障	bǎo zhàng	亻	to ensure; to guarantee; to safeguard
保质期	bǎo zhì qī	亻	shelf life; expiration date
保重	bǎo zhòng	亻	to take care of oneself
堡垒	bǎo lěi	土	fort
报仇	bào chóu	扌	to take revenge; to avenge
报酬	bào chou	扌	reward; remuneration
报废	bào fèi	扌	to scrap; to dispose of (sth worn-out or damaged)
报复	bào fù	扌	to make reprisals; to retaliate; revenge; retaliation
报社	bào shè	扌	newspaper (i.e. a company)
报亭	bào tíng	扌	kiosk; newsstand
报销	bào xiāo	扌	to submit an expense account; to apply for reimbursement; to write off
抱负	bào fù	扌	aspiration; ambition
豹	bào	豸	leopard; panther
暴风骤雨	bào fēng zhòu yǔ	日	violent wind and rainstorm; hurricane; tempest
暴利	bào lì	日	sudden huge profits
暴躁	bào zào	日	irascible; irritable; violent
爆冷门	bào lěng mén	火	an upset (esp. in sports); unexpected turn of events; to pull off a coup
爆满	bào mǎn	火	filled to capacity (of theater, stadium, gymnasium etc)
爆竹	bào zhú	火	firecracker
卑鄙	bēi bǐ	十	base; mean; contemptible
悲哀	bēi āi	心	grieved; sorrowful
悲观	bēi guān	心	pessimistic
悲欢离合	bēi huān lí hé	心	joys and sorrows; partings and reunions; the vicissitudes of life
悲痛	bēi tòng	心	grieved; sorrowful
碑	bēi	石	a monument; an upright stone tablet; stele
贝壳	bèi ké	贝	shell; conch; cowry
备课	bèi kè	夂	(of a teacher) to prepare lessons
备受	bèi shòu	夂	to fully experience (good or bad)
备用	bèi yòng	夂	reserve; spare; alternate
背面	bèi miàn	⺼	the back; the reverse side; the wrong side
背叛	bèi pàn	⺼	to betray
背诵	bèi sòng	⺼	to recite; to repeat from memory
被捕	bèi bǔ	衤	to be arrested; under arrest
奔	bēn	大	to hurry; to rush; to run quickly
奔波	bēn bō	大	to rush about; to be constantly on the move
奔赴	bēn fù	大	to rush to; to hurry to
本分	běn fèn	木	(to play) one's part; one's role; one's duty
本能	běn néng	木	instinct
本钱	běn qián	木	capital; (fig.) asset; advantage; the means (to do sth)
本色	běn sè	木	inherent qualities; natural qualities; distinctive character
本性	běn xìng	木	natural instincts; nature; inherent quality
本意	běn yì	木	original idea; real intention; etymon
本着	běn zhe	木	based on...; in conformance with..; taking as one's main principle
笨蛋	bèn dàn	⺮	fool; idiot
笨重	bèn zhòng	⺮	heavy; cumbersome; unwieldy
崩溃	bēng kuì	山	to collapse; to crumble; to fall apart
绷	bēng	纟	variant of 绷; variant of 绷
绷带	bēng dài	纟	bandage (loanword)
蹦	bèng	足	to jump; to bounce; to hop
逼近	bī jìn	辶	to press on towards; to close in on; to approach
逼迫	bī pò	辶	to force; to compel; to coerce
逼真	bī zhēn	辶	lifelike; true to life; distinctly
鼻涕	bí tì	鼻	nasal mucus; snivel; snot
比比皆是	bǐ bǐ jiē shì	比	can be found everywhere
比不上	bǐ bù shàng	比	can't compare with
比起	bǐ qǐ	比	compared with
比试	bǐ shì	比	to have a competition; to measure with one's hand or arm; to make a gesture of measuring
比喻	bǐ yù	比	to compare; to liken to; metaphor
鄙视	bǐ shì	阝	to despise; to disdain; to look down upon
必不可少	bì bù kě shǎo	心	absolutely necessary; indispensable; essential
必定	bì dìng	心	to be bound to; to be sure to
弊病	bì bìng	廾	malady; evil; malpractice
弊端	bì duān	廾	systemic problem (sometimes refers specifically to corrupt practices)
碧绿	bì lǜ	石	dark green
壁画	bì huà	土	mural (painting); fresco
避难	bì nàn	辶	refuge; to take refuge; to seek asylum (political etc)
避暑	bì shǔ	辶	to be away for the summer holidays; to spend a holiday at a summer resort; to prevent sunstroke
边疆	biān jiāng	辶	border area; borderland; frontier
边界	biān jiè	辶	boundary; border
边远	biān yuǎn	辶	far from the center; remote; outlying
编号	biān hào	纟	to number; numbering; serial number
编剧	biān jù	纟	to write a play; scenario; dramatist
编排	biān pái	纟	to arrange; to lay out
编写	biān xiě	纟	to compile
编造	biān zào	纟	to compile; to draw up; to fabricate
鞭策	biān cè	革	to spur on; to urge on; to encourage sb (e.g. to make progress)
鞭炮	biān pào	革	firecrackers; string of small firecrackers
贬值	biǎn zhí	贝	to become devaluated; to devaluate; to depreciate
变革	biàn gé	又	to transform; to change
变幻莫测	biàn huàn mò cè	又	to change unpredictably; unpredictable; erratic
变迁	biàn qiān	又	changes; vicissitudes
变异	biàn yì	又	variation
变质	biàn zhì	又	to degenerate; to deteriorate; (of food) to go bad; to go off; (geology) metamorphism
便道	biàn dào	亻	pavement; sidewalk; shortcut
便饭	biàn fàn	亻	an ordinary meal; simple home cooking
便捷	biàn jié	亻	convenient and fast
便利店	biàn lì diàn	亻	convenience store
遍布	biàn bù	辶	to cover the whole (area); to be found throughout
辨别	biàn bié	辛	to distinguish; to differentiate; to discern; to recognize; to tell
辨认	biàn rèn	辛	to recognize; to identify
辩	biàn	辛	to dispute; to debate; to argue
辩护	biàn hù	辛	to speak in defense of; to argue in favor of; to defend
辩解	biàn jiě	辛	to explain; to justify; to defend (a point of view etc)
辫子	biàn zi	辛	plait; braid; pigtail
标	biāo	木	mark; sign; label
标榜	biāo bǎng	木	to flaunt; to advertise; to parade
标本	biāo běn	木	specimen; sample; the root cause and symptoms of a disease
标签	biāo qiān	木	label; tag; (computing) tab (GUI element)
标示	biāo shì	木	to indicate
标语	biāo yǔ	木	written slogan; placard
标致	biāo zhi	木	beautiful (of woman); pretty
飙升	biāo shēng	风	to rise rapidly; to soar
表白	biǎo bái	衣	to explain oneself; to express; to reveal one's thoughts or feelings
表决	biǎo jué	衣	to decide by vote; to vote
表率	biǎo shuài	衣	example; model
表述	biǎo shù	衣	to formulate; enunciation; to explain sth precisely
表态	biǎo tài	衣	to declare one's position; to say where one stands
表彰	biǎo zhāng	衣	to honor; to commend; to cite (in dispatches)
憋	biē	心	to choke; to stifle; to restrain
别具匠心	bié jù jiàng xīn	刂	to show ingenuity; (of a design) clever; brilliantly conceived
别看	bié kàn	刂	don't be fooled by the fact that
别扭	biè niu	刂	awkward; difficult; uncomfortable
别墅	bié shù	刂	villa
别说	bié shuō	刂	to say nothing of; not to mention; let alone
别提了	bié tí le	刂	say no more; don't bring it up; drop the subject
别致	bié zhì	刂	unusual; unique
彬彬有礼	bīn bīn yǒu lǐ	彡	refined and courteous; urbane
滨海	bīn hǎi	氵	coastal; bordering the sea
缤纷	bīn fēn	纟	vast and various; rich and diverse
冰棍儿	bīng gùn r	冫	ice lolly; popsicle
冰山	bīng shān	冫	iceberg
丙	bǐng	一	third of the ten Heavenly Stems 干; third in order; letter "C" or Roman "III" in list "A, B, C", or "I, II, III" etc
秉承	bǐng chéng	禾	to take orders; to receive commands; to carry on (a tradition)
并非	bìng fēi	干	really isn't
并购	bìng gòu	干	merger and acquisition (M and A); acquisition; to take over
并列	bìng liè	干	to stand side by side; to be juxtaposed
并行	bìng xíng	干	to proceed in parallel; side by side (of two processes, developments, thoughts etc)
病床	bìng chuáng	疒	hospital bed; sickbed
病症	bìng zhèng	疒	disease; illness
拨	bō	扌	to push aside with the hand, foot, a stick etc; to dial; to allocate
拨款	bō kuǎn	扌	to allocate funds; appropriation
拨通	bō tōng	扌	to get through to sb on the phone
波及	bō jí	氵	to spread to; to involve; to affect
波澜	bō lán	氵	billows; great waves (fig. of a story with great momentum)
波涛	bō tāo	氵	great waves; billows
波折	bō zhé	氵	twists and turns
剥	bāo	刂	to peel; to skin; to shell
剥夺	bō duó	刂	to deprive; to expropriate; to strip (sb of his property)
剥削	bō xuē	刂	to exploit; exploitation
伯伯	bó bo	亻	father's elder brother; uncle
伯父	bó fù	亻	father's elder brother; term of respect for older man
伯母	bó mǔ	亻	wife of father's elder brother; aunt; (polite form of address for a woman who is about the age of one's mother)
驳回	bó huí	马	to reject; to turn down; to overrule
脖子	bó zi	⺼	neck
搏斗	bó dòu	扌	to wrestle; to fight; to struggle
补给	bǔ jǐ	衤	supply; replenishment; to replenish
补救	bǔ jiù	衤	to remedy
哺育	bǔ yù	口	to feed; (fig.) to nurture; to foster
捕捉	bǔ zhuō	扌	to catch; to seize; to capture
不耻下问	bù chǐ xià wèn	一	not feel ashamed to ask and learn from one's subordinates
不辞而别	bù cí ér bié	一	to leave without saying good-bye
不得而知	bù dé ér zhī	一	unknown; unable to find out
不得已	bù dé yǐ	一	to act against one's will; to have no alternative but to; to have to
不定	bù dìng	一	indefinite; indeterminate; (botany) adventitious
不妨	bù fáng	一	there is no harm in; might as well
不服	bù fú	一	not to accept sth; to want to have sth overruled or changed; to refuse to obey or comply
不服气	bù fú qì	一	unwilling to concede; defiant; indignant
不假思索	bù jiǎ sī suǒ	一	(idiom) to act without taking time to think; to react instantly; to fire from the hip
不见得	bù jiàn de	一	not necessarily; not likely
不解	bù jiě	一	to not understand; to be puzzled by; indissoluble
不经意	bù jīng yì	一	not paying attention; carelessly; by accident
不景气	bù jǐng qì	一	slack; in a slump
不堪	bù kān	一	cannot bear; cannot stand; utterly
不可避免	bù kě bì miǎn	一	unavoidably
不可思议	bù kě sī yì	一	inconceivable (idiom); unimaginable; unfathomable
不肯	bù kěn	一	Refuse
不了了之	bù liǎo liǎo zhī	一	to settle a matter by leaving it unsettled; to end up with nothing definite
不理	bù lǐ	一	to refuse to acknowledge; to pay no attention to; to take no notice of
不利于	bù lìyú	一	is harmful to
不难	bù nán	一	Not difficult
不平	bù píng	一	uneven; injustice; unfairness
不起眼	bù qǐ yǎn	一	unremarkable; nothing out of the ordinary
不容	bù róng	一	must not; cannot; to not allow
不如说	bùrú shuō	一	rather say
不慎	bù shèn	一	incautious; inattentive
不适	bù shì	一	unwell; indisposed; out of sorts
不算	bù suàn	一	to not calculate; to not count; to not be considered (as)
不同寻常	bù tóng xún cháng	一	out of the ordinary; unusual
不为人知	bù wéi rén zhī	一	not known to anyone; secret; unknown
不惜	bù xī	一	not stint; not spare; not hesitate (to do sth)
不相上下	bù xiāng shàng xià	一	equally matched; about the same
不像话	bù xiàng huà	一	unreasonable; shocking; outrageous
不屑	bù xiè	一	to disdain to do sth; to think sth not worth doing; to feel it beneath one's dignity
不懈	bù xiè	一	untiring; unremitting; indefatigable
不亚于	bù yà yú	一	no less than; not inferior to
不已	bù yǐ	一	endlessly; incessantly
不以为然	bù yǐ wéi rán	一	not to accept as correct (idiom); to object; to disapprove; to take exception to
不亦乐乎	bù yì lè hū	一	lit. isn't that a joy? (quote from Confucius); fig. (jocular) extremely; awfully
不翼而飞	bù yì ér fēi	一	to disappear without trace; to vanish all of a sudden; to spread fast
不宜	bù yí	一	not suitable; inadvisable; inappropriate
不用说	bù yòng shuō	一	needless to say; it goes without saying
不由得	bù yóu de	一	can't help; cannot but
不由自主	bù yóu zì zhǔ	一	can't help; involuntarily (idiom)
不予	bùyǔ	一	to withhold, to refuse
不约而同	bù yuē ér tóng	一	to agree by chance (idiom); taking the same action without prior consultation
不正之风	bù zhèng zhī fēng	一	unhealthy tendency
不知	bù zhī	一	not to know; unaware; unknowingly
不知不觉	bù zhī bù jué	一	unconsciously; unwittingly
不准	bù zhǔn	一	not to allow; to forbid; to prohibit
布局	bù jú	巾	arrangement; composition; layout
步伐	bù fá	止	pace; (measured) step; march
步入	bù rù	止	to step into; to enter
步骤	bù zhòu	止	procedure; step
部件	bù jiàn	阝	part; component
部署	bù shǔ	阝	to dispose; to deploy; deployment
猜谜	cāi mí	犭	to answer a riddle; to guess (i.e. form an opinion without much evidence)
猜想	cāi xiǎng	犭	to guess; to conjecture; to suppose; (math.) hypothesis
才华	cái huá	扌	talent
财经	cái jīng	贝	finance and economics
财力	cái lì	贝	financial resources
财物	cái wù	贝	property; belongings
财务	cái wù	贝	financial affairs
财政	cái zhèng	贝	finances (public); financial
裁	cái	衣	to cut out (as a dress); to cut; to trim
裁定	cái dìng	衣	ruling
裁决	cái jué	衣	ruling; adjudication
采	cǎi	釆	to pick; to pluck; to collect
采集	cǎi jí	釆	to gather; to collect; to harvest
采矿	cǎi kuàng	釆	mining
彩电	cǎi diàn	彡	color TV
彩虹	cǎi hóng	彡	rainbow
彩霞	cǎi xiá	彡	clouds tinged with sunset hues
菜市场	cài shì chǎng	艹	food market
参见	cān jiàn	厶	to refer to; see also; compare (cf.)
参军	cān jūn	厶	to join the army
参谋	cān móu	厶	staff officer; to give advice
参照	cān zhào	厶	to consult a reference; to refer to (another document)
餐桌	cān zhuō	食	dining table; dinner table
残	cán	歹	to destroy; to spoil; to ruin
残留	cán liú	歹	to remain; to be left over; residual; remnant; residue
残缺	cán quē	歹	badly damaged; shattered
残忍	cán rěn	歹	cruel; mean; merciless
惭愧	cán kuì	忄	ashamed
惨白	cǎn bái	忄	deathly pale
惨痛	cǎn tòng	忄	bitter; painful; deeply distressed
惨重	cǎn zhòng	忄	disastrous
灿烂	càn làn	火	to glitter; brilliant; splendid
掺	chān	扌	variant of 搀; to mix
沧桑	cāng sāng	氵	great changes; ups and downs; vicissitudes
苍蝇	cāng ying	艹	housefly
舱	cāng	舟	cabin; the hold of a ship or airplane
藏匿	cáng nì	艹	to cover up; to conceal; to go into hiding
藏品	cáng pǐn	艹	museum piece; collector's item; precious object
藏身	cáng shēn	艹	to hide; to go into hiding; to take refuge
操控	cāo kòng	扌	to control; to manipulate
操劳	cāo láo	扌	to work hard; to look after
操心	cāo xīn	扌	to worry about
槽	cáo	木	trough; manger; groove
草案	cǎo àn	艹	draft (legislation, proposal etc)
草坪	cǎo píng	艹	lawn
侧面	cè miàn	亻	lateral side; side; aspect
侧重	cè zhòng	亻	to place particular emphasis on
测算	cè suàn	氵	to take measurements and calculate
测验	cè yàn	氵	test; to test
层出不穷	céng chū bù qióng	尸	more and more emerge; innumerable succession; breeding like flies (idiom)
蹭	cèng	足	to rub against; to walk slowly; (coll.) to freeload
插手	chā shǒu	扌	to get involved in; to meddle; interference
插图	chā tú	扌	illustration
插嘴	chā zuǐ	扌	to interrupt (sb talking); to butt in; to cut into a conversation
查处	chá chǔ	木	to investigate and handle (a criminal case)
查明	chá míng	木	to investigate and find out; to ascertain
查找	chá zhǎo	木	to search for; to look up
茶道	chá dào	艹	Japanese tea ceremony; sado
茶馆儿	chá guǎn r	艹	a teashop
察觉	chá jué	宀	to sense; to perceive; to become aware of
察看	chá kàn	宀	to watch; to look carefully at
诧异	chà yì	讠	flabbergasted; astonished
差错	chā cuò	工	mistake; slip-up; fault; error; accident; mishap
差额	chā é	工	balance (financial); discrepancy (in a sum or quota); difference
搀	chān	扌	to take by the arm and assist; to mix; to blend
禅杖	chán zhàng	礻	the staff of a Buddhist monk
馋	chán	饣	gluttonous; greedy; to have a craving
缠	chán	纟	to wind around; to wrap round; to coil
产	chǎn	亠	to give birth; to reproduce; to produce
产地	chǎn dì	亠	source (of a product); place of origin; manufacturing location
产物	chǎn wù	亠	product; result (of)
产值	chǎn zhí	亠	value of output; output value
铲	chǎn	钅	to level off; to root up
铲子	chǎn zi	钅	shovel; spade; trowel
阐述	chǎn shù	门	to expound (a position); to elaborate (on a topic); to treat (a subject)
颤抖	chàn dǒu	页	to shudder; to shiver; to shake
猖狂	chāng kuáng	犭	savage; furious
偿还	cháng huán	亻	to repay; to reimburse
常理	cháng lǐ	巾	common sense; conventional reasoning and morals
常人	cháng rén	巾	ordinary person
常态	cháng tài	巾	normal state
常温	cháng wēn	巾	room temperature; ordinary temperatures
嫦娥	Cháng é	女	Chang'e, the lady in the moon (Chinese mythology); one of the Chang'e series of PRC lunar spacecraft
厂家	chǎng jiā	厂	factory; manufacturer; (coll.) a factory owner; the factory management
畅谈	chàng tán	日	to talk freely; to discuss without inhibition
畅销	chàng xiāo	日	to sell well; bestselling; chart-topping
倡议	chàng yì	亻	to suggest; to initiate; proposal
敞开	chǎng kāi	攵	to open wide; unrestrictedly
抄袭	chāo xí	扌	to plagiarize; to copy; to attack the flank or rear of an enemy
钞票	chāo piào	钅	paper money; a bill (e.g. 100 yuan)
超标	chāo biāo	走	to cross the limit; to be over the accepted norm; excessive
超车	chāo chē	走	to overtake (another car)
超前	chāo qián	走	to be ahead of one's time; to surpass or outdo one's predecessors; to be ahead of the pack
超速	chāo sù	走	to exceed the speed limit; to speed; high-speed
朝代	cháo dài	月	dynasty; reign (of a king)
朝气蓬勃	zhāo qì péng bó	月	full of youthful energy (idiom); vigorous; energetic; a bright spark
朝三暮四	zhāo sān mù sì	月	lit. say three in the morning but four in the evening (idiom); to change sth that is already settled upon; indecisive; to blow hot and cold
朝夕相处	zhāo xī xiāng chǔ	月	to spend all one's time together (idiom)
朝着	cháo zhe	月	towards
嘲弄	cháo nòng	口	to tease; to poke fun at; to make fun of
嘲笑	cháo xiào	口	to jeer at; to deride; to ridicule
吵嘴	chǎo zuǐ	口	to quarrel
车道	chē dào	车	traffic lane; driveway
车祸	chē huò	车	traffic accident; car crash
车间	chē jiān	车	workshop
车轮	chē lún	车	wheel
车速	chē sù	车	vehicle speed
车位	chē wèi	车	parking spot; unloading point; garage place
车厢	chē xiāng	车	carriage
车型	chē xíng	车	vehicle model (i.e. particular version of a car or motorcycle etc)
车轴	chē zhóu	车	axle
扯	chě	扌	to pull; to tear; (of cloth, thread etc) to buy
彻夜	chè yè	彳	the whole night
撤	chè	扌	to remove; to take away
撤换	chè huàn	扌	to dismiss and replace (sb); to replace (sb or sth)
沉甸甸	chén diàn diàn	氵	heavy
沉淀	chén diàn	氵	to settle; to precipitate; sedimentation
沉浸	chén jìn	氵	to soak; to permeate; to immerse
沉闷	chén mèn	氵	oppressive (of weather); heavy; depressed
沉迷	chén mí	氵	to be engrossed; to be absorbed with; to lose oneself in
沉思	chén sī	氵	to contemplate; to ponder; contemplation
沉稳	chén wěn	氵	steady; calm; unflustered
沉着	chén zhuó	氵	steady; calm and collected; not nervous
陈旧	chén jiù	阝	old-fashioned
陈列	chén liè	阝	to display; to exhibit
陈述	chén shù	阝	an assertion; to declare; to state
衬托	chèn tuō	衤	to set off
趁	chèn	走	to avail oneself of; to take advantage of
趁机	chèn jī	走	to seize an opportunity; to take advantage of situation
趁早	chèn zǎo	走	as soon as possible; at the first opportunity; the sooner the better
趁着	chènzhe	走	while
称呼	chēng hu	禾	to call; to address as; form of address; appellation
称作	chēng zuò	禾	to be called; to be known as
成才	chéng cái	戈	to make sth of oneself; to become a person who is worthy of respect
成家	chéng jiā	戈	to settle down and get married (of a man); to become a recognized expert
成年	chéng nián	戈	to grow to adulthood; fully grown; adult; the whole year
成千上万	chéng qiān shàng wàn	戈	lit. by the thousands and tens of thousands (idiom); untold numbers; innumerable; thousands upon thousands
成群结队	chéng qún jié duì	戈	making up a group, forming a troupe (idiom); in large numbers; as a large crowd
成天	chéng tiān	戈	(coll.) all day long; all the time
成问题	chéng wèn tí	戈	to be a problem; problematic; questionable
成型	chéng xíng	戈	to become shaped; to become formed
呈现	chéng xiàn	口	to appear; to emerge; to present (a certain appearance)
承包	chéng bāo	手	to contract; to undertake (a job)
承载	chéng zài	手	to bear the weight; to sustain
诚恳	chéng kěn	讠	sincere; honest; cordial
诚心诚意	chéng xīn chéng yì	讠	earnestly and sincerely (idiom); with all sincerity
诚意	chéng yì	讠	sincerity; good faith
诚挚	chéng zhì	讠	sincere; cordial
城墙	chéng qiáng	土	city wall
乘人之危	chéng rén zhī wēi	丿	to take advantage of sb's precarious position
惩处	chéng chǔ	心	to punish; to administer justice
惩罚	chéng fá	心	penalty; punishment; to punish
澄清	chéng qīng	氵	clear (of liquid); limpid; to clarify
橙汁	chéng zhī	木	orange juice
逞能	chěng néng	辶	to show off one's ability; to boast one's merits
逞强	chěng qiáng	辶	to show off; to try to be brave
秤	chēng	禾	variant of 称, to weigh
吃不上	chī bu shàng	口	unable to get anything to eat; to miss a meal
吃喝玩乐	chī hē wán lè	口	to eat, drink and be merry (idiom); to abandon oneself to a life of pleasure
吃苦	chī kǔ	口	to bear hardships
吃亏	chī kuī	口	to suffer losses; to come to grief; to lose out
痴呆	chī dāi	疒	imbecility; dementia
痴迷	chī mí	疒	infatuated; obsessed
痴心	chī xīn	疒	infatuation
池塘	chí táng	氵	pool; pond
驰名	chí míng	马	famous
迟迟	chí chí	辶	late (with a task etc); slow
迟疑	chí yí	辶	to hesitate
迟早	chí zǎo	辶	sooner or later
持	chí	扌	to hold; to grasp; to support
持久	chí jiǔ	扌	lasting; enduring; persistent
持之以恒	chí zhī yǐ héng	扌	to pursue unremittingly (idiom); to persevere
尺度	chǐ dù	尸	scale; yardstick
耻辱	chǐ rǔ	耳	disgrace; shame; humiliation
耻笑	chǐ xiào	耳	to sneer at sb; to ridicule
赤字	chì zì	赤	(financial) deficit; red letter
翅膀	chì bǎng	羽	wing
充	chōng	儿	sufficient; full; to fill; to serve as; to act as
充当	chōng dāng	儿	to serve as; to act as; to play the role of
充沛	chōng pèi	儿	abundant; plentiful; vigorous
充实	chōng shí	儿	rich; full; substantial
冲刺	chōng cì	冫	(sports) to sprint; to spurt; to dash; to put in a big effort to achieve a goal as the deadline approaches
冲浪	chōng làng	冫	to surf; surfing
冲洗	chōng xǐ	冫	to rinse; to wash; to develop (photographic film)
冲撞	chōng zhuàng	冫	to collide; jerking motion; to impinge
崇高	chóng gāo	山	majestic; sublime
崇尚	chóng shàng	山	to hold up (as an model); to hold in esteem; to revere
宠	chǒng	宀	to love; to pamper; to spoil
宠爱	chǒng ài	宀	to dote on sb
抽签	chōu qiān	扌	to perform divination with sticks; to draw lots; a ballot (in share dealing)
抽屉	chōu ti	扌	drawer
抽象	chōu xiàng	扌	abstract; abstraction
仇	chóu	亻	hatred; animosity; enmity
仇恨	chóu hèn	亻	to hate; hatred; enmity
仇人	chóu rén	亻	foe; one's personal enemy
愁眉苦脸	chóu méi kǔ liǎn	心	to look anxious (idiom); to look miserable
稠	chóu	禾	dense; crowded; thick
稠密	chóu mì	禾	dense
筹	chóu	⺮	chip (in gambling); token (for counting); ticket; to prepare; to plan; to raise (funds); resource; way; means
筹办	chóu bàn	⺮	to arrange; to make preparations
筹备	chóu bèi	⺮	preparations; to get ready for sth
筹措	chóu cuò	⺮	to raise (money)
筹划	chóu huà	⺮	to plan and prepare
筹集	chóu jí	⺮	to collect money; to raise funds
筹码	chóu mǎ	⺮	bargaining chip; gaming chip; casino token
丑恶	chǒu è	一	ugly; repulsive
丑陋	chǒu lòu	一	ugly
丑闻	chǒu wén	一	scandal
瞅	chǒu	目	(dialect) to look at
出版社	chū bǎn shè	凵	publishing house
出厂	chū chǎng	凵	to leave the factory (of finished goods)
出丑	chū chǒu	凵	shameful; scandalous; to be humiliated
出道	chū dào	凵	to start one's career; (of an entertainer) to make one's debut
出发点	chū fā diǎn	凵	starting point; (fig.) basis; motive
出风头	chū fēng tou	凵	to push oneself forward; to seek fame; to be in the limelight
出境	chū jìng	凵	to leave a country or region; outbound (tourism)
出局	chū jú	凵	(of a batter) to be put out (in baseball); to be dismissed (in cricket); (of a player or team) to be eliminated from a competition; (fig.) to be weeded out; to get the chop (in a competitive environment)
出具	chū jù	凵	to issue (document, certificate etc); to provide
出口成章	chū kǒu chéng zhāng	凵	(idiom) (of one's speech) eloquent; articulate
出卖	chū mài	凵	to offer for sale; to sell; to sell out; to betray
出毛病	chū máo bìng	凵	a problem appears; to break down
出难题	chū nán tí	凵	to raise a tough question
出人意料	chū rén yì liào	凵	unexpected (idiom); surprising
出任	chū rèn	凵	to take up a post; to start in a new job
出山	chū shān	凵	to leave the mountain (of a hermit); to come out of obscurity to a government job; to take a leading position
出身	chū shēn	凵	to be born of; to come from; family background
出示	chū shì	凵	to show; to take out and show to others; to display
出手	chū shǒu	凵	to dispose of; to spend (money); to undertake a task
出头	chū tóu	凵	to get out of a predicament; to stick out; to take the initiative
出土	chū tǔ	凵	to dig up; to appear in an excavation; unearthed
出息	chū xī	凵	to yield interest, profit etc; to exhale (Buddhism)
出血	chū xuè	凵	to bleed; bleeding; (fig.) to spend money in large amounts
出演	chū yǎn	凵	to appear (in a show etc); an appearance (on stage etc)
出洋相	chū yáng xiàng	凵	to make a fool of oneself
出游	chū yóu	凵	to go on a tour; to have an outing
出众	chū zhòng	凵	to stand out; outstanding
出主意	chū zhǔ yi	凵	to come up with ideas; to make suggestions; to offer advice
出资	chū zī	凵	to fund; to put money into sth; to invest
出自	chū zì	凵	to come from
出走	chū zǒu	凵	to leave home; to go off; to run away
初次	chū cì	刀	for the first time; first (meeting, attempt etc)
初衷	chū zhōng	刀	original intention
除此之外	chú cǐ zhī wài	阝	apart from this; in addition to this
除去	chú qù	阝	to eliminate; to remove; except for
除外	chú wài	阝	to exclude; not including sth (when counting or listing); except for
储备	chǔ bèi	亻	reserves; to store up
储蓄	chǔ xù	亻	to deposit money; to save; savings
处方	chǔ fāng	夂	medical prescription; to write out a prescription; (fig.) recommendation
处境	chǔ jìng	夂	situation (of a person)
处置	chǔ zhì	夂	to handle; to take care of; to punish
触动	chù dòng	角	to touch; to stir up (trouble or emotions); to move (sb's emotions or worry)
触犯	chù fàn	角	to violate; to offend
触觉	chù jué	角	sense of touch; tactile sensation
触摸	chù mō	角	to touch
触目惊心	chù mù jīng xīn	角	lit. shocks the eye, astonishes the heart (idiom); shocking; horrible to see; a ghastly sight
揣	chuāi	扌	to put into (one's pockets, clothes); Taiwan pr. [chuǎi]
揣测	chuǎi cè	扌	to guess; to conjecture
揣摩	chuǎi mó	扌	to analyze; to try to figure out; to try to fathom
踹	chuài	足	to kick; to trample; to tread on
川流不息	chuān liú bù xī	川	the stream flows without stopping (idiom); unending flow
穿过	chuān guò	穴	to pass through
穿小鞋	chuān xiǎo xié	穴	lit. to make sb wear tight shoes (idiom); to make life difficult for sb
穿越	chuān yuè	穴	to pass through; to traverse; to cross
穿着	chuān zhuó	穴	attire; clothes; dress
传承	chuán chéng	亻	to pass on (to future generations); passed on (from former times); a continued tradition
传记	zhuàn jì	亻	biography
传奇	chuán qí	亻	legendary; fantasy saga; romance
传染	chuán rǎn	亻	to infect; contagious
传染病	chuán rǎn bìng	亻	infectious disease; contagious disease; pestilence
传人	chuán rén	亻	to teach; to impart; a disciple
传授	chuán shòu	亻	to impart; to pass on; to teach
传闻	chuán wén	亻	rumor
船舶	chuán bó	舟	shipping; boats
船桨	chuán jiǎng	舟	oar
喘	chuǎn	口	to gasp; to pant; asthma
喘息	chuǎn xī	口	to gasp for breath; to take a breather
串门	chuàn mén	丨	to call on sb; to drop in; to visit sb's home
床位	chuáng wèi	广	bed (in hospital, hotel, train etc); berth; bunk
幢	chuáng	巾	banner
创	chuàng	刂	variant of 创
创伤	chuāng shāng	刂	wound; injury; trauma
创始人	chuàng shǐ rén	刂	creator; founder; initiator
吹了	chuī le	口	failed; busted; to have not succeeded; to have died; to have parted company; to have chilled (of a relationship)
吹牛	chuī niú	口	to talk big; to shoot off one's mouth; to chat (dialect)
吹捧	chuī pěng	口	to flatter; to laud sb's accomplishments; adulation
垂	chuí	土	to hang (down); droop; dangle
垂头丧气	chuí tóu sàng qì	土	hanging one's head dispiritedly (idiom); dejected; crestfallen
捶	chuí	扌	to beat (with a stick or one's fist); to thump; to pound
锤子	chuí zi	钅	hammer
纯粹	chún cuì	纟	pure; unadulterated; purely
纯洁	chún jié	纟	pure; clean and honest; to purify
纯朴	chún pǔ	纟	variant of 淳朴
醇厚	chún hòu	酉	mellow and rich; simple and kind
蠢	chǔn	虫	variant of 蠢; stupid
戳	chuō	戈	to jab; to poke; to stab
绰号	chuò hào	纟	nickname
瓷	cí	瓦	chinaware; porcelain; china
瓷器	cí qì	瓦	chinaware; porcelain
慈善	cí shàn	心	benevolent; charitable
慈祥	cí xiáng	心	kindly; benevolent (often of older person)
辞	cí	舌	old variant of 辞
辞呈	cí chéng	舌	(written) resignation
辞去	cí qù	舌	to resign; to quit
辞退	cí tuì	舌	to dismiss; to discharge; to fire
磁带	cí dài	石	magnetic tape
磁卡	cí kǎ	石	magnetic card; IC Card (telephone)
磁盘	cí pán	石	(computer) disk
此起彼伏	cǐ qǐ bǐ fú	止	up here, down there (idiom); to rise and fall in succession; no sooner one subsides, the next arises; repeating continuously
次日	cì rì	欠	next day; the morrow
伺候	cì hou	亻	to serve; to wait upon
伺机	sì jī	亻	to wait for an opportunity; to watch for one's chance
刺耳	cì ěr	刂	ear-piercing
刺骨	cì gǔ	刂	piercing; cutting; bone-chilling
刺绣	cì xiù	刂	to embroider; embroidery
赐	cì	贝	to confer; to bestow; to grant
赐教	cì jiào	贝	(honorific) to impart one's wisdom; to enlighten
匆匆	cōng cōng	勹	hurriedly
匆忙	cōng máng	勹	hasty; hurried
葱	cōng	艹	scallion; green onion
从今以后	cóng jīn yǐ hòu	人	from now on; henceforward
从来不	cóng lái bù	人	never
从容	cóng róng	人	to go easy; unhurried; calm
从容不迫	cóng róng bù pò	人	calm; unruffled
从头	cóng tóu	人	anew; from the start
从未	cóng wèi	人	never
从业	cóng yè	人	to practice (a trade)
从早到晚	cóng zǎo dào wǎn	人	from morning till night; from dawn to dusk; all day long
丛林	cóng lín	一	jungle; thicket; forest
凑	còu	冫	to gather together, pool or collect; to happen by chance; to move close to
凑合	còu he	冫	to bring together; to make do in a bad situation; to just get by
凑巧	còu qiǎo	冫	fortuitously; luckily; as chance has it
粗暴	cū bào	米	rough; cruel
粗糙	cū cāo	米	crude; gruff; rough
粗略	cū lu:è	米	rough (not precise or accurate); cursory
粗鲁	cū lǔ	米	coarse; crude (in one's manner); boorish
粗心大意	cū xīn dà yì	米	negligent; careless; inadvertent
促成	cù chéng	亻	to facilitate; to effect
簇拥	cù yōng	⺮	to crowd around; to escort
窜	cuàn	穴	to flee; to scuttle; to exile or banish
催	cuī	亻	to urge; to press; to prompt
催促	cuī cù	亻	to urge
催眠	cuī mián	亻	hypnosis
摧毁	cuī huǐ	扌	to destroy; to wreck
脆弱	cuì ruò	⺼	weak; frail
翠绿	cuì lǜ	羽	greenish-blue; emerald green
存放	cún fàng	子	to deposit; to store; to leave in sb's care
存心	cún xīn	子	deliberately
存折	cún zhé	子	passbook; bankbook
搓	cuō	扌	to rub or roll between the hands or fingers; to twist
磋商	cuō shāng	石	to consult; to discuss seriously; to negotiate
挫折	cuò zhé	扌	setback; reverse; check
措手不及	cuò shǒu bù jí	扌	no time to deal with it (idiom); caught unprepared
错别字	cuò bié zì	钅	incorrectly written or mispronounced characters
错觉	cuò jué	钅	misconception; illusion; misperception
错位	cuò wèi	钅	to be wrongly positioned; to be dislocated; to be misplaced; (medicine) to be in malposition; (fig.) erroneous; eccentric
错综复杂	cuò zōng fù zá	钅	tangled and complicated (idiom)
搭乘	dā chéng	扌	to ride as a passenger; to travel by (car, plane etc)
搭建	dā jiàn	扌	to build (esp. with simple materials); to knock together (a temporary shed); to rig up
达标	dá biāo	辶	to reach a set standard
答辩	dá biàn	⺮	to reply (to an accusation); to defend one's dissertation
打岔	dǎ chà	扌	interruption; to interrupt (esp. talk); to change the subject
打倒	dǎ dǎo	扌	to overthrow; to knock down; Down with ... !
打盹儿	dǎ dǔn r	扌	erhua variant of 打盹; to doze off
打交道	dǎ jiāo dào	扌	to come into contact with; to have dealings
打搅	dǎ jiǎo	扌	to disturb; to trouble; to bother
打捞	dǎ lāo	扌	to salvage; to dredge; to fish out (person or object from the sea)
打量	dǎ liang	扌	to size sb up; to look sb up and down; to take the measure of
打猎	dǎ liè	扌	to go hunting
打磨	dǎ mó	扌	to polish; to burnish; to shine
打通	dǎ tōng	扌	to open access; to establish contact; to remove a block
打仗	dǎ zhàng	扌	to fight a battle; to go to war
打招呼	dǎ zhāo hu	扌	to greet sb by word or action; to give prior notice
大包大揽	dà bāo dà lǎn	大	to take complete charge (idiom)
大笔	dàbǐ	大	Large
大臣	dà chén	大	chancellor (of a monarchy); cabinet minister
大吃一惊	dà chī yī jīng	大	to have a surprise (idiom); shocked or startled; gobsmacked
大大咧咧	dà dà liē liē	大	carefree; offhand; casual
大地	dà dì	大	earth; mother earth
大队	dà duì	大	group; a large body of; production brigade
大幅度	dà fú dù	大	by a wide margin; substantial
大公无私	dà gōng wú sī	大	selfless; impartial
大家庭	dà jiā tíng	大	extended family; big family; harmonious group
大街小巷	dà jiē xiǎo xiàng	大	great streets and small alleys (idiom); everywhere in the city
大惊小怪	dà jīng xiǎo guài	大	to make a fuss about nothing (idiom)
大局	dà jú	大	overall situation; the big picture
大款	dà kuǎn	大	very wealthy person
大面积	dà miàn jī	大	large area; (fig.) (of a problem) (occurring) on a massive scale
大名鼎鼎	dà míng dǐng dǐng	大	grand reputation; renowned; famous
大模大样	dà mú dà yàng	大	boldly; ostentatiously; poised; self-assured; Taiwan pr. [dà mó dà yàng]
大棚	dà péng	大	greenhouse; polytunnel
大片	dà piàn	大	wide expanse; large area; vast stretch
大气	dà qì	大	atmosphere (surrounding the earth); imposing; impressive; stylish
大厦	dà shà	大	(used in the names of grand buildings such as 百老汇大厦 Broadway Mansions (in Shanghai) or 帝国大厦 Empire State Building etc)
大数据	dà shù jù	大	big data (computing)
大肆	dà sì	大	wantonly; without restraint (of enemy or malefactor); unbridled
大体	dà tǐ	大	in general; more or less; in rough terms; basically; on the whole; overall situation; the big picture; cadaver for dissection in training medical students
大体上	dà tǐ shàng	大	overall; in general terms
大同小异	dà tóng xiǎo yì	大	virtually the same; differing only on small points
大腕儿	dà wàn r	大	erhua variant of 大腕; (coll.) big name; (coll.) big shot
大选	dà xuǎn	大	general election
大雁	dà yàn	大	wild goose
大意	dà yì	大	general idea; main idea
大有可为	dà yǒu kě wéi	大	with great prospects for the future (idiom); well worth doing
大宗	dà zōng	大	large amount; staple; influential family of long standing
歹徒	dǎi tú	歹	evildoer; malefactor; gangster
逮	dǎi	辶	(coll.) to catch; to seize
逮捕	dài bǔ	辶	to arrest; to apprehend; an arrest
代号	dài hào	亻	code name
代理人	dài lǐ rén	亻	agent
代言人	dài yán rén	亻	spokesperson
带队	dài duì	巾	to lead a team; to lead a group; group leader
带路	dài lù	巾	to lead the way; to guide; to show the way; (fig.) to instruct
带头	dài tóu	巾	to take the lead; to be the first; to set an example
带头人	dài tóu rén	巾	leader
怠工	dài gōng	心	to slacken off in one's work; to go slow (as a form of strike)
怠慢	dài màn	心	to slight; to neglect
单薄	dān bó	丷	weak; frail; thin
单边	dān biān	丷	unilateral
单方面	dān fāng miàn	丷	unilateral
单身	dān shēn	丷	unmarried; single
担	dān	扌	to undertake; to carry; to shoulder
担当	dān dāng	扌	to take upon oneself; to assume
担负	dān fù	扌	to shoulder; to bear; to undertake
担子	dàn zi	扌	carrying pole and the loads on it; burden; task
耽搁	dān ge	耳	to tarry; to delay; to stop over
耽误	dān wu	耳	to delay; to hold up; to waste time
胆怯	dǎn qiè	⺼	timidity; timid; cowardly
胆子	dǎn zi	⺼	courage; nerve; guts
但愿	dàn yuàn	亻	if only (sth were possible); I wish (that)
诞辰	dàn chén	讠	birthday
弹性	tán xìng	弓	flexibility; elasticity
淡化	dàn huà	氵	to water down; to play down; to trivialize
淡季	dàn jì	氵	off season; slow business season; see also 季
蛋白质	dàn bái zhì	虫	protein
当即	dāng jí	⺌	at once; on the spot
当今	dāng jīn	⺌	current; present; now
当面	dāng miàn	⺌	to sb's face; in sb's presence
当日	dāng rì	⺌	on that day
当事人	dāng shì rén	⺌	persons involved or implicated; party (to an affair)
当晚	dāng wǎn	⺌	on that evening
当务之急	dāng wù zhī jí	⺌	top priority job; matter of vital importance
当下	dāng xià	⺌	immediately; at once; at that moment
当心	dāng xīn	⺌	to take care; to look out
当着	dāng zhe	⺌	in front of; in the presence of
当真	dàng zhēn	⺌	to take seriously; serious; No joking, really!
当之无愧	dāng zhī wú kuì	⺌	fully deserving, without any reservations (idiom); entirely worthy (of a title, honor etc)
当众	dāng zhòng	⺌	in public; in front of everybody
荡漾	dàng yàng	艹	to ripple; to undulate; also written 荡漾
档次	dàng cì	木	grade; class; quality
导弹	dǎo dàn	寸	(guided) missile
导航	dǎo háng	寸	navigation
导火索	dǎo huǒ suǒ	寸	fuse (for explosive)
导师	dǎo shī	寸	tutor; teacher; academic advisor
导向	dǎo xiàng	寸	to be oriented towards; orientation
岛屿	dǎo yǔ	山	island
捣乱	dǎo luàn	扌	to disturb; to look for trouble; to stir up a row
到头来	dào tóu lái	刂	in the end; finally; as a result
到位	dào wèi	刂	to get to the intended location; to be in place; to be in position
倒计时	dào jì shí	亻	to count down; countdown
倒卖	dǎo mài	亻	to resell at a profit; to speculate
倒霉	dǎo méi	亻	to have bad luck; to be out of luck
倒数	dào shǔ	亻	to count backwards (from 10 down to 0); to count down; from the bottom (lines on a page)
倒塌	dǎo tā	亻	to collapse (of building); to topple over
倒下	dǎo xià	亻	to collapse; to topple over
悼念	dào niàn	忄	to grieve
盗	dào	皿	to steal; to rob; to plunder
盗窃	dào qiè	皿	to steal
道具	dào jù	辶	prop (theater); paraphernalia; (gaming) item
稻草	dào cǎo	禾	rice straw
德	dé	彳	virtue; goodness; morality
地步	dì bù	土	stage; degree (to which a situation has evolved); situation
地道	dì dào	土	tunnel; causeway
地段	dì duàn	土	section; district
地理	dì lǐ	土	geography
地毯	dì tǎn	土	carpet; rug
地下水	dì xià shuǐ	土	groundwater
地狱	dì yù	土	hell; infernal; underworld
地域	dì yù	土	area; district; region
地质	dì zhì	土	geology
得不偿失	dé bù cháng shī	彳	the gains do not make up for the losses (idiom)
得当	dé dàng	彳	appropriate; suitable
得力	dé lì	彳	able; capable; competent
得失	dé shī	彳	gains and losses; success and failure; merits and demerits
得手	dé shǒu	彳	to go smoothly; to come off; to succeed
得体	dé tǐ	彳	appropriate to the occasion; fitting
得天独厚	dé tiān dú hòu	彳	blessed by heaven (idiom); enjoying exceptional advantages; favored by nature
得益于	dé yì yú	彳	to benefit from; thanks to
得意扬扬	dé yì yáng yáng	彳	variant of 洋
得知	dé zhī	彳	to find out; to learn of
得罪	dé zuì	彳	to commit an offense; to violate the law; excuse me! (formal)
灯笼	dēng lóng	火	lantern
灯泡	dēng pào	火	light bulb; see also 电灯泡; third-wheel or unwanted third party spoiling a couple's date (slang)
登机	dēng jī	癶	to board a plane
登陆	dēng lù	癶	to land; to come ashore; to make landfall (of typhoon etc)
蹬	dēng	足	to step on; to tread on; to wear (shoes)
凳子	dèng zi	几	stool; small seat
瞪	dèng	目	to open (one's eyes) wide; to stare at; to glare at
低调	dī diào	亻	low pitch; quiet (voice); subdued
低估	dī gū	亻	to underestimate; to underrate
低谷	dī gǔ	亻	valley; trough (as opposed to peaks); fig. low point
低价	dī jià	亻	low price
低迷	dī mí	亻	blurred (landscape etc); low (spirits); in a slump (economy)
低碳	dī tàn	亻	(attributive) low-carbon; low-carb (diet)
低下	dī xià	亻	low status; lowly; to lower (one's head)
堤	dī	土	dike; Taiwan pr. [tí]
堤坝	dī bà	土	dam; dike
笛子	dí zi	⺮	bamboo flute
底层	dǐ céng	广	ground or first floor; bottom (of a pile); lowest rung (of society)
底线	dǐ xiàn	广	bottom line; the limit of what one is prepared to accept; (sports) baseline; (sewing) under thread
底蕴	dǐ yùn	广	inside information; concrete details
底子	dǐ zi	广	base; foundation; bottom
抵触	dǐ chù	扌	to conflict; to contradict
抵挡	dǐ dǎng	扌	to resist; to hold back; to stop
抵消	dǐ xiāo	扌	to counteract; to cancel out; to offset
抵押	dǐ yā	扌	to provide (an asset) as security for a loan; to put up collateral
抵御	dǐ yù	扌	to resist; to withstand
抵制	dǐ zhì	扌	to resist; to boycott; to refuse (to cooperate)
弟子	dì zǐ	弓	disciple; follower
帝国	dì guó	巾	empire; imperial
帝国主义	dì guó zhǔ yì	巾	imperialism
递交	dì jiāo	辶	to present; to give; to hand over
第一手	dì yī shǒu	⺮	first-hand
第一线	dì yī xiàn	⺮	front line; forefront
颠倒	diān dǎo	页	to turn upside down; to reverse; back to front
颠覆	diān fù	页	to topple (i.e. knock over); to capsize; fig. to overturn (a regime, by plotting or subversion)
巅峰	diān fēng	山	summit; apex; pinnacle (of one's career etc)
典范	diǎn fàn	八	model; example; paragon
点火	diǎn huǒ	灬	to ignite; to light a fire; to agitate
点击率	diǎn jī lǜ	灬	click-through rate (CTR) (Internet)
点评	diǎn píng	灬	to comment; a point by point commentary
点心	diǎn xin	灬	light refreshments; pastry; dim sum (in Cantonese cooking)
点缀	diǎn zhuì	灬	to decorate; to adorn; sprinkled
点子	diǎn zi	灬	spot; point; dot
电报	diàn bào	曰	telegram; cable; telegraph
电铃	diàn líng	曰	electric bell
电网	diàn wǎng	曰	electricity grid; power grid; electrified wire netting
电线	diàn xiàn	曰	wire; power cord
电信	diàn xìn	曰	telecommunications
电讯	diàn xùn	曰	telecommunications; telecom
垫	diàn	土	pad; cushion; mat
垫底	diàn dǐ	土	to put sth on the bottom; to eat sth to tide oneself over until mealtime; to lay the foundation
垫子	diàn zi	土	cushion; mat; pad
惦记	diàn jì	忄	to think of; to keep thinking about; to be concerned about
淀粉	diàn fěn	氵	starch; amylum (C6H10O5)n
奠定	diàn dìng	大	to establish; to fix; to settle
殿堂	diàn táng	殳	palace; hall; temple buildings
刁难	diāo nàn	刁	to be hard on sb; to deliberately make things difficult; Taiwan pr. [diāo nán]
叼	diāo	口	to hold with one's mouth (as a smoker with a cigarette or a dog with a bone)
雕	diāo	隹	variant of 雕, to engrave
雕刻	diāo kè	隹	to carve; to engrave; carving
雕塑	diāo sù	隹	a statue; a Buddhist image; sculpture
吊销	diào xiāo	口	to suspend (an agreement); to revoke
钓鱼	diào yú	钅	to fish (with line and hook); to dupe
调度	diào dù	讠	to dispatch (vehicles, staff etc); to schedule; to manage
调侃	tiáo kǎn	讠	to ridicule; to tease; to mock
调控	tiáo kòng	讠	to regulate; to control
调料	tiáo liào	讠	condiment; seasoning; flavoring
调试	tiáo shì	讠	to debug; to adjust components during testing; debugging
掉队	diào duì	扌	to fall behind; to drop out
掉头	diào tóu	扌	to turn one's head; to turn round; to turn about
爹	diē	父	dad
迭起	dié qǐ	辶	continuously arising; to arise repeatedly
叠	dié	又	variant of 叠
丁	dīng	一	male adult; the 4th of the 10 Heavenly Stems 干; fourth (used like "4" or "D")
叮嘱	dīng zhǔ	口	to warn repeatedly; to urge; to exhort again and again
盯	dīng	目	to watch attentively; to fix one's attention on; to stare at
钉	dīng	钅	nail; to follow closely; to keep at sb (to do sth)
钉子	dīng zi	钅	nail; snag; saboteur
顶多	dǐng duō	页	at most; at best
顶级	dǐng jí	页	top-notch; first-rate
顶尖	dǐng jiān	页	peak; apex; world best
订单	dìng dān	讠	(purchase) order
订购	dìng gòu	讠	to place an order; to subscribe
订婚	dìng hūn	讠	to get engaged
订立	dìng lì	讠	to conclude (treaty, contract, agreement etc); to set up (a rule etc)
定金	dìng jīn	宀	down payment; advance payment
定居	dìng jū	宀	to settle (in some city, country etc); to take up residence
定论	dìng lùn	宀	final conclusion; accepted argument
定为	dìng wèi	宀	set to
定向	dìng xiàng	宀	to orientate; directional; directed
定心丸	dìng xīn wán	宀	tranquilizer; sth that sets one's mind at ease
定义	dìng yì	宀	definition; to define
定做	dìng zuò	宀	to have something made to order
丢掉	diū diào	一	to lose; to throw away; to discard
丢脸	diū liǎn	一	to lose face; humiliation
丢弃	diū qì	一	to discard; to abandon
丢人	diū rén	一	to lose face
丢失	diū shī	一	to lose; to misplace
东奔西走	dōng bēn xī zǒu	一	to run this way and that (idiom); to rush about busily; to bustle about; to hopscotch
东道主	dōng dào zhǔ	一	host; official host (e.g. venue for games or a conference)
东张西望	dōng zhāng xī wàng	一	to look in all directions (idiom); to glance around
董事	dǒng shì	艹	board member
董事会	dǒng shì huì	艹	board of directors
董事长	dǒng shì zhǎng	艹	chairman of the board of directors
懂事	dǒng shì	忄	to grow beyond the naivete of childhood; to be aware of what is going on in the world; (esp. of a child) sensible; thoughtful; intelligent
动不动	dòng bu dòng	力	(typically followed by 就) apt to (lose one's temper, catch a cold etc); at the drop of a hat
动弹	dòng tan	力	to budge
动荡	dòng dàng	力	variant of 动荡
动感	dòng gǎn	力	sense of movement (often in a static work of art); dynamic; vivid
动工	dòng gōng	力	to start (a building project)
动静	dòng jìng	力	(detectable) movement; (sign of) activity; movement and stillness
动脉	dòng mài	力	artery
动身	dòng shēn	力	to go on a journey; to leave
动听	dòng tīng	力	pleasant to listen to
动向	dòng xiàng	力	trend; tendency
动用	dòng yòng	力	to utilize; to put sth to use
冻结	dòng jié	冫	to freeze (water etc); (fig.) to freeze (assets, prices etc)
栋	dòng	木	classifier for houses or buildings; ridgepole (old)
栋梁	dòng liáng	木	ridgepole; ridgepole and beams; person able to bear heavy responsibility
都会	dū huì	阝	city; metropolis
兜	dōu	儿	pocket; bag; to wrap up or hold in a bag
兜儿	dōu r	儿	erhua variant of 兜; pocket; bag
兜售	dōu shòu	儿	to hawk; to peddle
抖	dǒu	扌	to tremble; to shake out; to reveal
陡	dǒu	阝	steep; precipitous; abrubtly
斗	dǒu	斗	dry measure for grain equal to ten 升 or one-tenth of a 石; decaliter; peck
斗志	dòu zhì	斗	will to fight; fighting spirit
豆浆	dòu jiāng	豆	soy milk
豆子	dòu zi	豆	bean; pea
逗	dòu	辶	to tease (playfully); to entice; (coll.) to joke; (coll.) funny; amusing
督促	dū cù	目	to supervise and urge completion of a task; to urge on
独	dú	犭	alone; independent; single
独唱	dú chàng	犭	(in singing) solo; to solo
独家	dú jiā	犭	exclusive
独立自主	dú lì zì zhǔ	犭	independent and autonomous (idiom); self-determination; to act independently; to maintain control over one's own affairs
独身	dú shēn	犭	unmarried; single
独一无二	dú yī wú èr	犭	unique and unmatched (idiom); unrivalled; nothing compares with it
堵塞	dǔ sè	土	to clog up; blockage
妒忌	dù jì	女	to be jealous of (sb's achievements etc); to be envious; envy
杜绝	dù jué	木	to put an end to
度假	dù jià	广	to go on holidays; to spend one's vacation
渡过	dù guò	氵	to cross over; to pass through
端正	duān zhèng	立	upright; regular; proper
短缺	duǎn quē	矢	shortage
短暂	duǎn zàn	矢	of short duration; brief; momentary
段落	duàn luò	殳	phase; time interval; paragraph
断定	duàn dìng	斤	to conclude; to determine; to come to a judgment
断断续续	duàn duàn xù xù	斤	intermittent; off and on; discontinuous
断裂	duàn liè	斤	fracture; rupture; to break apart
堆砌	duī qì	土	lit. to pile up (bricks); to pack; fig. to pad out (writing with fancy phrases)
队形	duì xíng	阝	formation
对白	duì bái	寸	dialogue (in a movie or a play)
对策	duì cè	寸	countermeasure for dealing with a situation
对称	duì chèn	寸	symmetry; symmetrical
对得起	duì de qǐ	寸	not to let sb down; to treat sb fairly; be worthy of
对联	duì lián	寸	rhyming couplet; pair of lines of verse written vertically down the sides of a doorway
对弈	duì yì	寸	to play go, chess etc
对照	duì zhào	寸	to contrast; to compare; to place side by side for comparison (as parallel texts)
对峙	duì zhì	寸	to stand opposite; to confront; confrontation
对准	duì zhǔn	寸	to aim at; to target; to point at
兑换	duì huàn	儿	to convert; to exchange
兑现	duì xiàn	儿	(of a check etc) to cash; to honor a commitment
敦促	dūn cù	攵	to press; to urge; to hasten
敦厚	dūn hòu	攵	genuine; honest and sincere
炖	dùn	火	to stew
顿时	dùn shí	页	immediately; suddenly
多边	duō biān	夕	multilateral
多功能	duō gōng néng	夕	multifunctional; multifunction
多亏	duō kuī	夕	thanks to; luckily
多劳多得	duō láo duō dé	夕	work more and get more
多年来	duō nián lái	夕	for the past many years
多心	duō xīn	夕	oversensitive; suspicious
多余	duō yú	夕	superfluous; unnecessary; surplus
多元	duō yuán	夕	poly-; multi-; multielement
哆嗦	duō suo	口	to tremble; to shiver; uncontrolled shaking of the body
夺冠	duó guàn	大	to seize the crown; fig. to win a championship; to win gold medal
夺魁	duó kuí	大	to seize; to win
躲避	duǒ bì	身	to hide; to evade; to dodge
躲藏	duǒ cáng	身	to conceal oneself; to go into hiding; to take cover
堕落	duò luò	土	to degrade; to degenerate; to become depraved
舵手	duò shǒu	舟	helmsman
讹诈	é zhà	讠	to extort under false pretenses; to blackmail; to bluff
俄语	É yǔ	亻	Russian (language)
鹅	é	鸟	variant of 鹅
额外	é wài	页	extra; added; additional
厄运	è yùn	厂	bad luck; misfortune; adversity
恶	ě	心	used in 恶心
恶化	è huà	心	to worsen
恶劣	è liè	心	vile; nasty; of very poor quality
恶性	è xìng	心	malignant; wicked; vicious (circle)
恶意	è yì	心	malice; evil intention
掠夺	lu:è duó	扌	to plunder; to rob
略	lu:è	田	brief; sketchy; outline; summary; to omit
略微	lu:è wēi	田	a little bit; slightly
遏制	è zhì	辶	to check; to contain; to hold back
鳄鱼	è yú	鱼	alligator; crocodile
恩赐	ēn cì	心	favor; to give charity to sb out of pity
恩惠	ēn huì	心	favor; grace
恩情	ēn qíng	心	kindness; affection; grace
恩怨	ēn yuàn	心	gratitude and grudges; resentment; grudges
而已	ér yǐ	而	that's all; nothing more
耳光	ěr guāng	耳	a slap on the face
耳目一新	ěr mù yī xīn	耳	a pleasant change; a breath of fresh air; refreshing
耳熟能详	ěr shú néng xiáng	耳	what's frequently heard can be repeated in detail (idiom)
耳闻目睹	ěr wén mù dǔ	耳	to witness personally
二手车	èr shǒu chē	二	second-hand car
二氧化碳	èr yǎng huà tàn	二	carbon dioxide CO2
发布会	fā bù huì	又	news conference; briefing
发财	fā cái	又	to get rich
发愁	fā chóu	又	to worry; to fret; to be anxious
发电机	fā diàn jī	又	electricity generator; dynamo
发抖	fā dǒu	又	to tremble; to shake; to shiver
发愤图强	fā fèn tú qiáng	又	to be strongly determined to succeed (idiom)
发光	fā guāng	又	to emit light; to shine; to glow; to glisten; to be luminous
发火	fā huǒ	又	to catch fire; to ignite; to detonate
发酵	fā jiào	又	to ferment; (fig.) (of trends, emotions or repercussions etc) to bubble away; to simmer; to develop
发掘	fā jué	又	to excavate; to explore; (fig.) to unearth
发愣	fā lèng	又	to stare blankly; to be in a daze
发脾气	fā pí qì	又	to get angry
发起人	fā qǐ rén	又	proposer; initiator; founding member
发热	fā rè	又	to have a high temperature; feverish; unable to think calmly
发誓	fā shì	又	to vow; to pledge; to swear
发泄	fā xiè	又	to give vent to (one's feelings)
发型	fà xíng	又	hairstyle; coiffure; hairdo
发扬	fā yáng	又	to develop; to make full use of
发扬光大	fā yáng guāng dà	又	to develop and promote; to carry forward; to bring to great height of development
发育	fā yù	又	to develop; to mature; growth
发源地	fā yuán dì	又	place of origin; birthplace; source
发作	fā zuò	又	to flare up; to break out
阀门	fá mén	门	valve (mechanical)
帆	fān	巾	variant of 帆
帆船	fān chuán	巾	sailboat
翻番	fān fān	羽	to double; to increase by a certain number of times
翻来覆去	fān lái fù qù	羽	to toss and turn (sleeplessly); again and again
翻天覆地	fān tiān fù dì	羽	sky and the earth turning upside down (idiom); fig. complete confusion; everything turned on its head
凡	fán	几	ordinary; commonplace; mundane
烦闷	fán mèn	火	moody; gloomy
烦恼	fán nǎo	火	to be worried; to be distressed; worries
烦躁	fán zào	火	jittery; twitchy; fidgety
繁华	fán huá	糸	flourishing; bustling
繁忙	fán máng	糸	busy; bustling
繁体字	fán tǐ zì	糸	traditional Chinese character
繁重	fán zhòng	糸	heavy; burdensome; heavy-duty
反驳	fǎn bó	又	to retort; to refute
反差	fǎn chā	又	contrast; discrepancy
反常	fǎn cháng	又	unusual; abnormal
反弹	fǎn tán	又	to bounce; to bounce back; to boomerang
反倒	fǎn dào	又	but on the contrary; but expectedly
反感	fǎn gǎn	又	to be disgusted with; to dislike; bad reaction
反过来	fǎn guo lái	又	conversely; in reverse order; in an opposite direction
反击	fǎn jī	又	to strike back; to beat back; to counterattack
反馈	fǎn kuì	又	to send back information; feedback
反面	fǎn miàn	又	reverse side; backside; the other side (of a problem etc)
反省	fǎn xǐng	又	to reflect upon oneself; to examine one's conscience; to question oneself
反思	fǎn sī	又	to think back over sth; to review; to revisit
返还	fǎn huán	辶	restitution; return of something to its original owner; remittance
犯愁	fàn chóu	犭	to worry; to be anxious
泛滥	fàn làn	氵	to be in flood; to overflow (the banks); to inundate
饭碗	fàn wǎn	饣	rice bowl; fig. livelihood; job
范畴	fàn chóu	艹	category
贩卖	fàn mài	贝	to sell; to peddle; to traffic
方方面面	fāng fāng miàn miàn	方	all sides; all aspects; multifaceted
方向盘	fāng xiàng pán	方	steering wheel
方言	fāng yán	方	topolect; dialect
防盗	fáng dào	阝	to guard against theft; anti-theft
防盗门	fáng dào mén	阝	security door
防护	fáng hù	阝	to defend; to protect
防火墙	fáng huǒ qiáng	阝	firewall
防卫	fáng wèi	阝	to defend; defensive; defense
防汛	fáng xùn	阝	flood control; anti-flood (precautions)
防疫	fáng yì	阝	to prevent epidemics
防御	fáng yù	阝	defense; to defend
妨碍	fáng ài	女	to hinder; to obstruct
妨害	fáng hài	女	to jeopardize; to be harmful to; to undermine
房地产	fáng dì chǎn	户	real estate
仿	fǎng	亻	to imitate; to copy
仿制	fǎng zhì	亻	to copy; to imitate; to make by imitating a model
访谈	fǎng tán	讠	to visit and discuss; to interview
纺织	fǎng zhī	纟	spinning and weaving
放过	fàng guò	攵	to let off; to let slip by; to let sb get away with sth
放水	fàng shuǐ	攵	to turn on the water; to let water out; (sports) to throw a game
放肆	fàng sì	攵	wanton; unbridled; presumptuous
放映	fàng yìng	攵	to show (a movie); to screen
放置	fàng zhì	攵	to put
放纵	fàng zòng	攵	to indulge; to pamper; to connive at
飞速	fēi sù	飞	swift; rapidly
飞往	fēi wǎng	飞	Go to
飞翔	fēi xiáng	飞	to circle in the air; to soar
飞跃	fēi yuè	飞	to leap
非得	fēi děi	非	(followed by a verb phrase, then – optionally – 不可, or 不行 etc) must
非法	fēi fǎ	非	illegal
非凡	fēi fán	非	out of the ordinary; unusually (good, talented etc)
非金属	fēi jīn shǔ	非	nonmetal (chemistry)
绯闻	fēi wén	纟	sex scandal
肥料	féi liào	⺼	fertilizer; manure
肥胖	féi pàng	⺼	fat; obese
肥沃	féi wò	⺼	fertile
肥皂	féi zào	⺼	soap
诽谤	fěi bàng	讠	to slander; to libel
废	fèi	广	to abolish; to abandon; to abrogate
废除	fèi chú	广	to abolish; to abrogate; to repeal
废话	fèi huà	广	nonsense; rubbish; superfluous words
废品	fèi pǐn	广	production rejects; seconds; scrap
废寝忘食	fèi qǐn wàng shí	广	to neglect sleep and forget about food (idiom); to skip one's sleep and meals; to be completely wrapped up in one's work
废物	fèi wù	广	rubbish; waste material; useless person
废墟	fèi xū	广	ruins
沸沸扬扬	fèi fèi yáng yáng	氵	bubbling and gurgling; hubbubing; abuzz
沸腾	fèi téng	氵	(of a liquid) to boil; (of sentiments etc) to boil over; to flare up
费劲	fèi jìn	贝	to require effort; strenuous
分辨	fēn biàn	刀	to distinguish; to differentiate; to resolve
分寸	fēn cun	刀	propriety; appropriate behavior; proper speech or action
分担	fēn dān	刀	to share (a burden, a cost, a responsibility)
分割	fēn gē	刀	to cut up; to break up
分红	fēn hóng	刀	dividend; to award a bonus
分化	fēn huà	刀	to split apart; differentiation
分量	fēn liàng	刀	(vector) component
分泌	fēn mì	刀	to secrete; secretion
分明	fēn míng	刀	clear; distinct; evidently
分歧	fēn qí	刀	divergent; difference (of opinion, position); disagreement; (math.) bifurcation
分外	fèn wài	刀	exceptionally; not one's responsibility or job
分赃	fēn zāng	刀	to share the booty; to divide ill-gotten gains
分支	fēn zhī	刀	branch (of company, river etc); to branch; to diverge
吩咐	fēn fù	口	to tell; to instruct; to command
芬芳	fēn fāng	艹	perfume; fragrant
氛围	fēn wéi	气	ambience; atmosphere
坟	fén	土	grave; tomb; embankment
坟墓	fén mù	土	grave; tomb
焚烧	fén shāo	火	to burn; to set on fire
粉	fěn	米	powder; cosmetic face powder; food prepared from starch; noodles or pasta made from any kind of flour
粉丝	fěn sī	米	bean vermicelli; mung bean starch noodles; Chinese vermicelli
粉碎	fěn suì	米	to crush; to smash; to shatter
份额	fèn é	亻	share; portion
奋力	fèn lì	大	to do everything one can; to spare no effort; to strive
奋勇	fèn yǒng	大	dauntless; to summon up courage and determination; using extreme force of will
粪	fèn	米	manure; dung
粪便	fèn biàn	米	excrement; feces; night soil
丰富多彩	fēng fù duō cǎi	丨	richly colorful
丰厚	fēng hòu	丨	generous; ample
丰满	fēng mǎn	丨	ample; well developed; fully rounded
丰盛	fēng shèng	丨	rich; sumptuous
丰硕	fēng shuò	丨	plentiful; substantial; rich (in resources etc)
风波	fēng bō	风	disturbance; crisis; disputes
风采	fēng cǎi	风	svelte; elegant manner; graceful bearing
风餐露宿	fēng cān lù sù	风	lit. to eat in the open air and sleep outdoors (idiom); fig. to rough it
风范	fēng fàn	风	air; manner; model
风风雨雨	fēng fēng yǔ yǔ	风	trials and tribulations; ups and downs
风和日丽	fēng hé rì lì	风	moderate wind, beautiful sun (idiom); fine sunny weather, esp. in springtime
风浪	fēng làng	风	wind and waves; rough waters; (fig.) hardship
风力	fēng lì	风	wind force; wind power
风流	fēng liú	风	distinguished and accomplished; outstanding; talented in letters and unconventional in lifestyle
风貌	fēng mào	风	style; manner; ethos
风气	fēng qì	风	general mood; atmosphere; common practice
风情	fēng qíng	风	mien; bearing; grace
风趣	fēng qù	风	charm; humor; wit
风沙	fēng shā	风	sand blown by wind; sandstorm
风尚	fēng shàng	风	current custom; current way of doing things
风水	fēng shuǐ	风	feng shui; geomancy
风味	fēng wèi	风	distinctive flavor; distinctive style
风雨	fēng yǔ	风	wind and rain; the elements; (fig.) trials and hardships
风云	fēng yún	风	weather; unstable situation
风筝	fēng zhēng	风	kite
封顶	fēng dǐng	寸	to put a roof (on a building); to cap the roof (finishing a building project); fig. to put a ceiling (on spending, prize, ambition etc)
封建	fēng jiàn	寸	system of enfeoffment; feudalism; feudal
封面	fēng miàn	寸	cover (of a publication)
封锁	fēng suǒ	寸	to blockade; to seal off; to lock down
疯子	fēng zi	疒	madman; lunatic
峰回路转	fēng huí lù zhuǎn	山	the mountain road twists around each new peak (idiom); (of a mountain road) twisting and turning; fig. an opportunity has come unexpectedly
蜂蜜	fēng mì	虫	honey
逢	féng	辶	to meet by chance; to come across; (of a calendar event) to come along
讽刺	fěng cì	讠	to satirize; to mock; irony
凤凰	fèng huáng	几	phoenix
缝	féng	纟	to sew; to stitch
缝合	féng hé	纟	to sew together; suture (in surgery); to sew up (a wound)
否决	fǒu jué	口	to veto; to overrule
孵化	fū huà	子	breeding; to incubate; innovation (esp. in commerce and marketing)
敷	fū	攵	to spread; to lay out; to apply (powder, ointment etc)
扶持	fú chí	扌	to help; to assist
服饰	fú shì	月	apparel; clothing and personal adornment
服务器	fú wù qì	月	server (computer)
服用	fú yòng	月	to take (medicine)
俘获	fú huò	亻	to capture (enemy property or personnel); capture (physics: absorption of subatomic particle by an atom or nucleus)
俘虏	fú lǔ	亻	captive
浮力	fú lì	氵	buoyancy
浮现	fú xiàn	氵	to appear before one's eyes; to come into view; to float into appearance
浮躁	fú zào	氵	fickle and impatient; restless; giddy
福气	fú qi	礻	good fortune; a blessing
辐射	fú shè	车	radiation
抚摸	fǔ mō	扌	to gently caress and stroke; to pet; to fondle
抚恤	fǔ xù	扌	(of an organization that has a duty of care) to give financial support to relatives of sb who has died or suffered serious injury
抚养	fǔ yǎng	扌	to foster; to bring up; to raise
抚养费	fǔ yǎng fèi	扌	child support payment (after a divorce)
斧子	fǔ zi	斤	axe; hatchet
俯首	fǔ shǒu	亻	to bend one's head
辅导	fǔ dǎo	车	to give guidance; to mentor; to counsel
腐败	fǔ bài	肉	corruption; to corrupt; to rot
腐化	fǔ huà	肉	to rot; to decay; to become corrupt
腐烂	fǔ làn	肉	to rot; to putrefy; (fig.) corrupt
腐蚀	fǔ shí	肉	corrosion; to corrode (degrade chemically); to rot
腐朽	fǔ xiǔ	肉	rotten; decayed; decadent
付费	fù fèi	亻	to pay; to cover the costs
付款	fù kuǎn	亻	to pay a sum of money; payment
负面	fù miàn	贝	negative; the negative side
负有	fù yǒu	贝	to be responsible for
附	fù	阝	variant of 附
附带	fù dài	阝	supplementary; incidentally; in parentheses
附和	fù hè	阝	to agree; to go along with; to echo (what sb says)
附加	fù jiā	阝	additional; annex
附属	fù shǔ	阝	subsidiary; auxiliary; attached
复查	fù chá	夊	to check again; to re-examine
复发	fù fā	夊	to recur (of a disease); to reappear; to relapse (into a former bad state)
复合	fù hé	夊	(of people who were estranged) to be reconciled; (of a couple) to get back together
复活	fù huó	夊	to revive; (lit. and fig.) to come back to life; (religion) resurrection
复兴	fù xīng	夊	to revive; to rejuvenate
复原	fù yuán	夊	to restore (sth) to (its) former condition; to recover from illness; recovery
赴	fù	走	to go; to visit (e.g. another country); to attend (a banquet etc)
副作用	fù zuò yòng	刂	side effect
富含	fù hán	宀	to contain in great quantities; rich in
富豪	fù háo	宀	rich and powerful person
富强	fù qiáng	宀	rich and powerful
富翁	fù wēng	宀	rich person; millionaire; billionaire
富裕	fù yù	宀	prosperous; well-to-do; well-off
富足	fù zú	宀	rich; plentiful
赋予	fù yǔ	贝	to assign; to entrust (a task); to give
腹部	fù bù	⺼	abdomen; belly; flank
腹泻	fù xiè	⺼	diarrhea; to have the runs
覆盖	fù gài	覀	to cover
改版	gǎi bǎn	攵	to revise the current edition; revised edition
改编	gǎi biān	攵	to adapt; to rearrange; to revise
改动	gǎi dòng	攵	to alter; to modify; to revise
改革开放	gǎi gé kāi fàng	攵	to reform and open to the outside world; refers to Deng Xiaoping's policies from around 1980
改良	gǎi liáng	攵	to improve (sth); to reform (a system)
改名	gǎi míng	攵	to change one's name
改日	gǎi rì	攵	another day; some other day
改为	gǎi wéi	攵	to change into
改邪归正	gǎi xié guī zhèng	攵	to mend one's ways (idiom); to turn over a new leaf
钙	gài	钅	calcium (chemistry)
盖子	gài zi	皿	cover; lid; shell
概况	gài kuàng	木	general situation; summary
概率	gài lǜ	木	probability (math.)
概论	gài lùn	木	outline; introduction; survey
甘心	gān xīn	甘	to be willing to; to resign oneself to
肝脏	gān zàng	⺼	liver
尴尬	gān gà	尢	awkward; embarrassed
赶赴	gǎn fù	走	to hurry; to rush
赶往	gǎn wǎng	走	to hurry to (somewhere)
敢情	gǎn qing	攵	actually; as it turns out; indeed
感	gǎn	心	to feel; to move; to touch
感触	gǎn chù	心	one's thoughts and feelings; emotional stirring; moved
感恩	gǎn ēn	心	to be grateful
感激	gǎn jī	心	to be grateful; to appreciate; thankful
感慨	gǎn kǎi	心	to sigh with sorrow, regret etc; rueful; deeply moved
感染	gǎn rǎn	心	to infect; infection; (fig.) to influence
感染力	gǎn rǎn lì	心	infectiousness (of a disease); appeal; power; impact (of an image, marketing message, performance etc)
感叹	gǎn tàn	心	to sigh (with feeling); to lament
感性	gǎn xìng	心	perception; perceptual; sensibility
干部	gàn bù	十	cadre; official; officer
干戈	gān gē	十	weapons of war; arms
干旱	gān hàn	十	drought; arid; dry
干事	gàn shi	十	administrator; executive secretary
干燥	gān zào	十	to dry (of weather, paint, cement etc); desiccation; dull
刚毅	gāng yì	刂	resolute; steadfast; stalwart
杠铃	gàng líng	木	barbell
纲领	gāng lǐng	纟	program (i.e. plan of action); guiding principle
纲要	gāng yào	纟	outline; essential points
缸	gāng	缶	jar; vat; classifier for loads of laundry
钢	gāng	钅	steel
港	gǎng	氵	harbor; port
高昂	gāo áng	高	to hold (one's head) high; expensive; high (spirits etc)
高傲	gāo ào	高	arrogant; haughty; proud
高超	gāo chāo	高	excellent; superlative
高低	gāo dī	高	height; altitude (aviation); pitch (music)
高调	gāo diào	高	high-sounding speech; bombast; high-profile
高额	gāo é	高	high quota; large amount
高尔夫球	gāo ěr fū qiú	高	golf; golf ball
高峰期	gāo fēng qī	高	peak period; rush hour
高贵	gāo guì	高	grandeur; noble
高空	gāo kōng	高	high altitude
高龄	gāo líng	高	elderly
高明	gāo míng	高	brilliant; superior; wise
高山	gāo shān	高	high mountain; alpine mountain
高效	gāo xiào	高	efficient; highly effective
高新技术	gāo xīn jì shù	高	high tech; high technology
高血压	gāo xuè yā	高	high blood pressure; hypertension
高压	gāo yā	高	high pressure; high-handed
高雅	gāo yǎ	高	dainty; elegance; elegant
高涨	gāo zhǎng	高	to surge up; to rise; (of tensions etc) to run high
搞鬼	gǎo guǐ	扌	to make mischief; to play tricks
搞笑	gǎo xiào	扌	to get people to laugh; funny; hilarious
告	gào	口	to say; to tell; to announce
告辞	gào cí	口	to say goodbye; to take one's leave
告诫	gào jiè	口	to warn; to admonish
告示	gào shi	口	announcement
告知	gào zhī	口	to inform
告状	gào zhuàng	口	to tell on sb; to complain (to a teacher, a superior etc); to bring a lawsuit
戈壁	Gē bì	戈	Gobi (desert)
胳膊	gē bo	⺼	arm
鸽子	gē zi	鸟	pigeon; dove; various birds of the family Columbidae
割	gē	刂	to cut; to cut apart
搁	gē	扌	to place; to put aside; to shelve
搁浅	gē qiǎn	扌	to be stranded (of ship); to run aground; fig. to run into difficulties and stop
搁置	gē zhì	扌	to shelve; to set aside
歌剧	gē jù	欠	Western opera
歌颂	gē sòng	欠	to sing the praises of; to extol; to eulogize
歌舞	gē wǔ	欠	singing and dancing
歌咏	gē yǒng	欠	to sing
革命	gé mìng	革	to withdraw the mandate of heaven (and transition to a new dynasty) (original meaning); revolution; revolutionary
格	gé	木	square; frame; rule
格格不入	gé gé bù rù	木	(idiom) inharmonious; incompatible
格局	gé jú	木	structure; pattern; layout
格式	gé shì	木	form; specification; format
隔阂	gé hé	阝	misunderstanding; estrangement; (language etc) barrier
隔离	gé lí	阝	to separate; to isolate
个案	gè àn	丨	individual case; special case
个头儿	gè tóu r	丨	size; height; stature
各奔前程	gè bèn qián chéng	口	each goes his own way (idiom); each person has his own life to lead
各式各样	gè shì gè yàng	口	(of) all kinds and sorts; various
根基	gēn jī	木	foundation
根深蒂固	gēn shēn dì gù	木	deep-rooted (problem etc)
根源	gēn yuán	木	origin; root (cause)
根治	gēn zhì	木	to bring under permanent control; to effect a radical cure
跟不上	gēn bu shàng	足	not able to keep up with
跟上	gēn shàng	足	to catch up with; to keep pace with
跟踪	gēn zōng	足	to follow sb's tracks; to tail; to shadow
耕地	gēng dì	耒	arable land; to plow land
耿直	gěng zhí	耳	honest; frank; candid
更改	gēng gǎi	曰	to alter
更衣室	gēng yī shì	曰	change room; dressing room; locker room; (euphemism) toilet
工地	gōng dì	工	construction site
工会	gōng huì	工	labor union; trade union
工科	gōng kē	工	engineering as an academic subject
工商界	gōng shāng jiè	工	industry; the world of business
工序	gōng xù	工	working procedure; process
工整	gōng zhěng	工	fine work; carefully and neatly done
工作量	gōng zuò liàng	工	workload; volume of work
弓	gōng	弓	a bow (weapon); to bend; to arch (one's back etc)
公安局	gōng ān jú	八	public security bureau (government office similar in function to a police station)
公车	gōng chē	八	bus; abbr. for 公共汽车; car belonging to an organization and used by its members (government car, police car, company car etc)
公道	gōng dào	八	justice; fairness; public highway
公费	gōng fèi	八	at public expense
公共场所	gōng gòng chǎng suǒ	八	public place
公关	gōng guān	八	public relations
公函	gōng hán	八	official letter
公积金	gōng jī jīn	八	official reserves; accumulated fund
公开信	gōng kāi xìn	八	open letter
公款	gōng kuǎn	八	public money
公立	gōng lì	八	public (e.g. school, hospital)
公墓	gōng mù	八	public cemetery
公仆	gōng pú	八	public servant
公顷	gōng qǐng	八	hectare
公然	gōng rán	八	openly; publicly; undisguised
公示	gōng shì	八	to make known to the public (for information or to seek comments); public notification
公事	gōng shì	八	work-related matters; documents
公务	gōng wù	八	official business
公益	gōng yì	八	public good; public welfare; public interest
公益性	gōngyì xìng	八	Public welfare
公用	gōng yòng	八	public; for public use
公寓	gōng yù	八	apartment building; block of flats
公约	gōng yuē	八	convention (i.e. international agreement)
公证	gōng zhèng	八	notarization; notarized; acknowledgement
公职	gōng zhí	八	civil service; public office; government job
功	gōng	力	meritorious deed or service; achievement; result
功臣	gōng chén	力	minister who has given outstanding service
功底	gōng dǐ	力	training in the basic skills; knowledge of the fundamentals
功劳	gōng láo	力	contribution; meritorious service; credit
功力	gōng lì	力	merit; efficacy; competence
功率	gōng lǜ	力	rate of work; power (output)
功效	gōng xiào	力	efficacy
攻	gōng	攵	to attack; to accuse; to study
攻读	gōng dú	攵	to major (in a field); to study a specialty to obtain a higher degree
攻关	gōng guān	攵	to storm a strategic pass; fig. to tackle a key problem
供	gōng	亻	to provide; to supply
供不应求	gōng bù yìng qiú	亻	supply does not meet demand
供奉	gòng fèng	亻	to consecrate; to enshrine and worship; an offering (to one's ancestors)
供暖	gōng nuǎn	亻	to supply heating (in a building); heating
供求	gōng qiú	亻	supply and demand (economics)
宫殿	gōng diàn	宀	palace
宫廷	gōng tíng	宀	court (of king or emperor)
恭维	gōng wei	⺗	to praise; to speak highly of; compliment
恭喜	gōng xǐ	⺗	to congratulate; (interj.) congratulations!
拱	gǒng	扌	to cup one's hands in salute; to surround; to arch
共鸣	gòng míng	八	(physics) to resonate; resonance; sympathetic response
共识	gòng shí	八	common understanding; consensus
共同体	gòng tóng tǐ	八	community
共性	gòng xìng	八	overall character
勾	gōu	勹	to attract; to arouse; to tick
勾画	gōu huà	勹	to sketch out; to delineate
勾结	gōu jié	勹	to collude with; to collaborate with; to gang up with
钩	gōu	钅	variant of 钩
钩子	gōu zi	钅	hook
构思	gòu sī	木	to design; to plot; to plan out
构想	gòu xiǎng	木	to conceive; concept
购	gòu	贝	to buy; to purchase
够呛	gòu qiàng	夕	unbearable; terrible; enough
估算	gū suàn	亻	assessment; evaluation
孤单	gū dān	子	lone; lonely; loneliness
孤立	gū lì	子	isolated; to isolate
孤零零	gū líng líng	子	lone; isolated and without help; all alone
孤陋寡闻	gū lòu guǎ wén	子	ignorant and inexperienced; ill-informed and narrow-minded
沽名钓誉	gū míng diào yù	氵	to angle for fame (idiom); to fish for compliments
辜负	gū fù	辛	to fail to live up (to expectations); unworthy (of trust); to let down
古董	gǔ dǒng	口	curio; antique
古怪	gǔ guài	口	strange; weird; eccentric
古迹	gǔ jì	口	places of historic interest; historical sites
古今中外	gǔ jīn zhōng wài	口	at all times and in all places (idiom)
古朴	gǔ pǔ	口	simple and unadorned (of art, architecture etc)
古人	gǔ rén	口	people of ancient times; the ancients; extinct human species such as Homo erectus or Homo neanderthalensis
股份	gǔ fèn	⺼	a share (in a company); stock
股民	gǔ mín	⺼	stock investor; share trader
股市	gǔ shì	⺼	stock market
骨干	gǔ gàn	骨	diaphysis (long segment of a bone); fig. backbone
骨气	gǔ qì	骨	unyielding character; courageous spirit; integrity
骨折	gǔ zhé	骨	to suffer a fracture; (of a bone) to break; fracture
鼓动	gǔ dòng	鼓	to urge (an activity that may be beneficial, harmful or neutral); to encourage; to agitate; to instigate; to incite; to beat; to flap (wings, a fan etc)
鼓舞	gǔ wǔ	鼓	heartening (news); to boost (morale)
固然	gù rán	囗	admittedly (it's true that...)
固执	gù zhí	囗	obstinate; stubborn; to fixate on
故	gù	攵	happening; instance; reason
顾不得	gù bu de	页	unable to change sth; unable to deal with
顾不上	gù bu shàng	页	cannot attend to or manage
顾及	gù jí	页	to take into consideration; to attend to
顾虑	gù lǜ	页	misgivings; apprehensions
顾全大局	gù quán dà jú	页	to take the big picture into consideration (idiom); to work for the benefits of all
雇	gù	隹	variant of 雇
雇佣	gù yōng	隹	to employ; to hire
雇员	gù yuán	隹	employee
雇主	gù zhǔ	隹	employer
瓜分	guā fēn	瓜	to partition; to divide up
瓜子	guā zǐ	瓜	melon seed; seeds of pumpkin, watermelon or sunflower etc, roasted and flavored, consumed as a snack
刮风	guā fēng	刂	to be windy
寡妇	guǎ fu	宀	widow
挂钩	guà gōu	扌	to couple; to link; to hook together; (fig.) (preceded by 与 + {entity}) to establish contact (with {entity}); (Tw) to collude (with {entity}); (fig.) to link (marketing efforts with production etc); to peg (welfare payments to inflation etc); to tie (remuneration to performance etc)
挂号	guà hào	扌	to register (at a hospital etc); to send by registered mail
挂念	guà niàn	扌	concerned
挂失	guà shī	扌	to report the loss of something
乖	guāi	丿	(of a child) obedient, well-behaved; clever; shrewd
乖巧	guāi qiǎo	丿	clever (child); smart; lovable
拐弯	guǎi wān	扌	to go round a curve; to turn a corner; fig. a new direction
拐杖	guǎi zhàng	扌	crutches; crutch; walking stick
怪不得	guài bu de	忄	no wonder!; so that's why!
怪物	guài wu	忄	monster; freak; eccentric person
怪异	guài yì	忄	monstrous; strange; strange phenomenon
关掉	guān diào	丷	to switch off; to shut off
关节	guān jié	丷	joint (physiology); key point; critical phase
关税	guān shuì	丷	customs duty; tariff
关头	guān tóu	丷	juncture; moment
关照	guān zhào	丷	to take care; to keep an eye on; to look after
观测	guān cè	见	to observe; to survey; observation (scientific etc)
观感	guān gǎn	见	one's impressions; observations
观摩	guān mó	见	to observe and emulate; to study (esp. following sb's example)
观赏	guān shǎng	见	to look at sth with pleasure; to watch (sth marvelous); ornamental
观望	guān wàng	见	to wait and see; to watch from the sidelines; to look around
官兵	guān bīng	宀	(military) officers and soldiers; officers and men; (old) government troops
官吏	guān lì	宀	bureaucrat; official
官僚	guān liáo	宀	bureaucrat; bureaucracy; bureaucratic
官僚主义	guān liáo zhǔ yì	宀	bureaucracy
官员	guān yuán	宀	official (in an organization or government); administrator
棺材	guān cai	木	coffin
管家	guǎn jiā	⺮	(old) butler; steward; manager; administrator; housekeeper; to manage a household
管教	guǎn jiào	⺮	to discipline; to teach; to guarantee
管理费	guǎn lǐ fèi	⺮	management fee
管辖	guǎn xiá	⺮	to administer; to have jurisdiction (over)
管用	guǎn yòng	⺮	efficacious; useful
管子	guǎn zi	⺮	tube; pipe; drinking straw
贯彻	guàn chè	贝	to implement; to put into practice; to carry out
贯穿	guàn chuān	贝	to run through; a connecting thread from beginning to end; to link
贯通	guàn tōng	贝	to link up; to thread together
惯	guàn	忄	accustomed to; used to; indulge
惯例	guàn lì	忄	convention; usual practice
惯性	guàn xìng	忄	(physics) inertia; (fig.) force of habit; tendency to do things in the accustomed way
灌	guàn	氵	to irrigate; to pour; to install (software)
灌溉	guàn gài	氵	to irrigate
灌输	guàn shū	氵	to imbue with; to inculcate; to instill into
罐	guàn	缶	can; jar; pot
罐头	guàn tou	缶	tin; can
光彩	guāng cǎi	儿	luster; splendor; radiance
光碟	guāng dié	儿	optical disc; compact disc; CD
光顾	guāng gù	儿	to visit (as a customer)
光滑	guāng huá	儿	glossy; sleek; smooth
光环	guāng huán	儿	ring of light; halo; (fig.) glory; splendor
光缆	guāng lǎn	儿	optical cable
光芒	guāng máng	儿	rays of light; brilliant rays; radiance
光明磊落	guāng míng lěi luò	儿	open and candid (idiom); straightforward and upright
光泽	guāng zé	儿	luster; gloss
广义	guǎng yì	广	broad sense; general sense
归根到底	guī gēn dào dǐ	彐	after all; in the final analysis; ultimately
归还	guī huán	彐	to return sth; to revert
归结	guī jié	彐	to sum up; to conclude; to put in a nutshell; conclusion; end (of a story etc)
归来	guī lái	彐	to return; to come back
归纳	guī nà	彐	to sum up; to summarize; to conclude from facts
归属	guī shǔ	彐	to belong to; to be affiliated to; to fall under the jurisdiction of
归宿	guī sù	彐	place to return to; home; final destination
龟	guī	龟	tortoise; turtle
规格	guī gé	见	standard; norm; specification
规矩	guī ju	见	lit. compass and set square; fig. established standard; rule
闺女	guī ˙nu:	门	maiden; unmarried woman; (coll.) daughter
瑰宝	guī bǎo	王	gem; (fig.) rare and valuable item; gem
轨迹	guǐ jì	车	locus; orbit; trajectory
柜台	guì tái	木	variant of 柜台
贵宾	guì bīn	贝	honored guest; distinguished guest; VIP
贵重	guì zhòng	贝	precious
贵族	guì zú	贝	lord; nobility; nobleman
桂花	guì huā	木	osmanthus flowers; Osmanthus fragrans
滚动	gǔn dòng	氵	to roll; (to do sth) in a loop; to scroll (computing)
棍	gùn	木	stick; rod; truncheon
棍子	gùn zi	木	stick; rod
国宝	guó bǎo	囗	national treasure
国防	guó fáng	囗	national defense
国画	guó huà	囗	traditional Chinese painting
国徽	guó huī	囗	national emblem; national coat of arms
国情	guó qíng	囗	the characteristics and circumstances particular to a country; current state of a country
国土	guó tǔ	囗	country's territory; national land
国学	guó xué	囗	Chinese national culture; studies of ancient Chinese civilization; the Imperial College (history)
国有	guó yǒu	囗	nationalized; public; government owned
果断	guǒ duàn	木	firm; decisive
果园	guǒ yuán	木	orchard
果真	guǒ zhēn	木	really; as expected; sure enough
裹	guǒ	衣	to wrap around; bundle; parcel; package; to press into service; to pressgang; to make off with (sth)
过半	guò bàn	辶	over fifty percent; more than half
过不去	guò bu qù	辶	to make life difficult for; to embarrass; unable to make it through
过错	guò cuò	辶	mistake; fault; responsibility (for a fault)
过道	guò dào	辶	passageway; corridor; aisle
过关	guò guān	辶	to cross a barrier; to get through (an ordeal); to pass (a test)
过奖	guò jiǎng	辶	to overpraise; to flatter
过节	guò jié	辶	to celebrate a festival; after the celebrations (i.e. once the festival is over)
过境	guò jìng	辶	to pass through a country's territory; transit
过滤	guò lǜ	辶	to filter; filter
过期	guò qī	辶	to be overdue; to exceed the time limit; to expire (as in expiration date)
过日子	guò rì zi	辶	to live one's life; to pass one's days; to get along
过剩	guò shèng	辶	to be excessive; to be more than is required
过失	guò shī	辶	error; fault; (law) negligence
过头	guò tóu	辶	to overdo it; to overstep the limit; excessively
过往	guò wǎng	辶	to come and go; to have friendly relations with; in the past
过意不去	guò yì bù qù	辶	to feel very apologetic
过瘾	guò yǐn	辶	to satisfy a craving; to get a kick out of sth; gratifying
过硬	guò yìng	辶	to have perfect mastery of sth; to be up to the mark
过早	guò zǎo	辶	premature; untimely; (dialect) to have breakfast; breakfast
咳嗽	ké sou	口	to cough
还款	huán kuǎn	辶	repayment; to pay back money
还原	huán yuán	辶	to restore to the original state; to reconstruct (an event); reduction (chemistry)
海岸	hǎi àn	氵	coastal; seacoast
海拔	hǎi bá	氵	height above sea level; elevation
海滨	hǎi bīn	氵	shore; seaside
海盗	hǎi dào	氵	pirate
海量	hǎi liàng	氵	huge volume
海绵	hǎi mián	氵	sponge (zoology); sponge (piece of absorbent material, either natural or made from plastic etc); foam rubber
海面	hǎi miàn	氵	sea level; sea surface
海内外	hǎi nèi wài	氵	domestic and international; at home and abroad
海滩	hǎi tān	氵	beach
海峡	hǎi xiá	氵	strait; channel
海啸	hǎi xiào	氵	tsunami
海域	hǎi yù	氵	sea area; territorial waters; maritime space
海运	hǎi yùn	氵	shipping by sea
海藻	hǎi zǎo	氵	seaweed; marine alga; kelp
骇人听闻	hài rén tīng wén	马	shocking; horrifying; atrocious
害虫	hài chóng	宀	injurious insect; pest
害臊	hài sào	宀	to be bashful; to feel ashamed
害羞	hài xiū	宀	shy; embarrassed; bashful
酣畅	hān chàng	酉	unrestrained; cheerful lack of inhibition, esp. for drinking or sleeping; to drink with abandon
酣睡	hān shuì	酉	to sleep soundly; to fall into a deep sleep
含糊	hán hu	口	ambiguous; vague; careless
含蓄	hán xù	口	to contain; to hold; (of a person or style etc) reserved
函授	hán shòu	凵	to teach by correspondence
涵盖	hán gài	氵	to cover; to comprise; to include
涵义	hán yì	氵	content; meaning; connotation
罕见	hǎn jiàn	⺳	rare; rarely seen
汗水	hàn shuǐ	氵	sweat; perspiration
旱	hàn	日	drought
旱灾	hàn zāi	日	drought
捍卫	hàn wèi	扌	to defend; to uphold; to safeguard
焊	hàn	火	to weld; to solder
航海	háng hǎi	舟	to sail the seas; maritime navigation; voyage
航天	háng tiān	舟	space flight
航天员	háng tiān yuán	舟	astronaut
航行	háng xíng	舟	to sail; to fly; to navigate
航运	háng yùn	舟	shipping; transport
毫不	háo bù	毛	hardly; not in the least; not at all
毫不犹豫	háo bù yóu yù	毛	without the slightest hesitation
毫无	háo wú	毛	not in the least; to completely lack
豪华	háo huá	豕	luxurious
好比	hǎo bǐ	女	to be just like; can be compared to
好歹	hǎo dǎi	女	good and bad; most unfortunate occurrence; in any case
好感	hǎo gǎn	女	good opinion; favorable impression
好坏	hǎo huài	女	good or bad; good and bad; standard; quality
好家伙	hǎo jiā huo	女	my God!; oh boy!; man!
好客	hào kè	女	hospitality; to treat guests well; to enjoy having guests
好评	hǎo píng	女	favorable criticism; positive evaluation
好奇心	hào qí xīn	女	interest in sth; curiosity; inquisitive
好说	hǎo shuō	女	easy to deal with; not a problem; (polite answer) you flatter me
好笑	hǎo xiào	女	laughable; funny; ridiculous
好心	hǎo xīn	女	kindness; good intentions
好心人	hǎo xīn rén	女	kindhearted person; good Samaritan
好意	hǎo yì	女	good intention; kindness
好在	hǎo zài	女	luckily; fortunately
号称	hào chēng	口	to be known as; to be nicknamed; to be purportedly
浩劫	hào jié	氵	calamity; catastrophe; apocalypse
耗	hào	耒	to waste; to spend; to consume
耗费	hào fèi	耒	to waste; to spend; to consume
耗时	hào shí	耒	time-consuming; to take a period of (x amount of time)
喝彩	hè cǎi	口	to acclaim; to cheer
禾苗	hé miáo	禾	seedling (of rice or other grain)
合唱	hé chàng	口	chorus; to chorus
合乎	hé hū	口	to accord with; to conform to
合伙	hé huǒ	口	to act jointly; to form a partnership
合计	hé jì	口	to add up the total; to figure what sth amounts to; to consider
合情合理	hé qíng hé lǐ	口	reasonable and fair (idiom)
合影	hé yǐng	口	to take a joint photo; group photo
合资	hé zī	口	joint venture
合作社	hé zuò shè	口	cooperative; workers' or agricultural producers' cooperative etc
何必	hé bì	亻	there is no need; why should
何处	hé chù	亻	whence; where
何苦	hé kǔ	亻	why bother?; is it worth the trouble?
何况	hé kuàng	亻	let alone; to say nothing of; besides
何时	hé shí	亻	when
和蔼	hé ǎi	口	kindly; nice; amiable
和解	hé jiě	口	to settle (a dispute out of court); to reconcile; settlement
和睦	hé mù	口	peaceful relations; harmonious
和平共处	hé píng gòng chǔ	口	peaceful coexistence of nations, societies etc
和气	hé qi	口	friendly; polite; amiable
和尚	hé shang	口	Buddhist monk
河流	hé liú	氵	river
河畔	hé pàn	氵	riverside; river plain
核	hé	木	pit; stone; nucleus
核电站	hé diàn zhàn	木	nuclear power plant
核对	hé duì	木	to check; to verify; to audit
核能	hé néng	木	nuclear energy
核实	hé shí	木	to verify; to check
核桃	hé tao	木	walnut
核武器	hé wǔ qì	木	nuclear weapon
荷花	hé huā	艹	lotus
贺电	hè diàn	贝	congratulatory telegram
贺信	hè xìn	贝	congratulatory letter or message
赫然	hè rán	赤	with astonishment; with a shock; awe-inspiringly
鹤立鸡群	hè lì jī qún	鸟	a crane in a flock of chicken (idiom); way above the common; manifestly superior
黑白	hēi bái	黑	black and white; right and wrong; monochrome
黑客	hēi kè	黑	hacker (computing) (loanword)
黑马	hēi mǎ	黑	dark horse; fig. unexpected winner
黑手	hēi shǒu	黑	(fig.) malign agent who manipulates from behind the scenes; hidden hand; (Tw) mechanic
黑心	hēi xīn	黑	ruthless and lacking in conscience; vicious mind full of hatred and jealousy; black core (flaw in pottery)
嘿	hēi	口	hey
痕迹	hén jì	疒	vestige; mark; trace
恨不得	hèn bu de	忄	wishing one could do sth; to hate to be unable; itching to do sth
哼	hēng	口	to groan; to snort; to hum
横七竖八	héng qī shù bā	木	in disorder; at sixes and sevens (idiom)
横向	héng xiàng	木	horizontal; orthogonal; perpendicular
轰	hōng	车	explosion; bang; boom
轰动	hōng dòng	车	to cause a sensation; to create a stir in (a place); commotion
轰炸	hōng zhà	车	to bomb; to bombard
哄	hōng	口	roar of laughter (onom.); hubbub; to roar (as a crowd)
哄堂大笑	hōng táng dà xiào	口	the whole room roaring with laughter (idiom)
烘干	hōng gān	火	to dry over a stove
烘托	hōng tuō	火	background (of a painting); backdrop; a foil (to set off something to advantage)
弘扬	hóng yáng	弓	to enhance; to promote; to enrich
红灯	hóng dēng	纟	red light
红火	hóng huǒ	纟	prosperous
红扑扑	hóng pū pū	纟	red; rosy; flushed
红润	hóng rùn	纟	ruddy; rosy; florid
红薯	hóng shǔ	纟	sweet potato
红眼	hóng yǎn	纟	to become infuriated; to see red; envious
宏观	hóng guān	宀	macro-; macroscopic; holistic
宏伟	hóng wěi	宀	grand; imposing; magnificent
洪亮	hóng liàng	氵	loud and clear; resonant
喉咙	hóu lóng	口	the throat
吼	hǒu	口	to roar; to howl; to shriek
后备	hòu bèi	口	reserve; backup
后备箱	hòu bèi xiāng	口	trunk; boot (of a car)
后代	hòu dài	口	descendant; progeny; posterity
后盾	hòu dùn	口	support; backing
后顾之忧	hòu gù zhī yōu	口	fears of trouble in the rear (idiom); family worries (obstructing freedom of action); worries about the future consequences; often in negative expressions, meaning "no worries about anything"
后期	hòu qī	口	late stage; later period
后勤	hòu qín	口	logistics
后人	hòu rén	口	later generation
后台	hòu tái	口	backstage area; behind-the-scenes supporter; (computing) back-end
后退	hòu tuì	口	to recoil; to draw back; to fall back
后续	hòu xù	口	follow-up; (dialect) to remarry
后遗症	hòu yí zhèng	口	(medicine) sequelae; residual effects; (fig.) repercussions
后裔	hòu yì	口	descendant
后者	hòu zhě	口	the latter
厚道	hòu dao	厂	kind and honest; generous; sincere
厚度	hòu dù	厂	thickness
候选人	hòu xuǎn rén	亻	candidate
呼风唤雨	hū fēng huàn yǔ	口	to call the wind and summon the rain (idiom); to exercise magical powers; fig. to stir up troubles
呼唤	hū huàn	口	to call out (a name etc); to shout
呼救	hū jiù	口	to call for help
呼声	hū shēng	口	a shout; fig. opinion or demand, esp. expressed by a group
呼吁	hū yù	口	to call on (sb to do sth); to appeal (to); an appeal
呼应	hū yìng	口	to conform (with); to echo; to correlate well
忽高忽低	hū gāo hū dī	心	alternately soaring and plunging
忽悠	hū you	心	to rock; to sway; to flicker (e.g. of lights reflected on water)
胡闹	hú nào	⺼	to act willfully and make a scene; to make trouble
胡说	hú shuō	⺼	to talk nonsense; drivel
胡思乱想	hú sī luàn xiǎng	⺼	to indulge in flights of fancy (idiom); to let one's imagination run wild
湖泊	hú pō	氵	lake
互补	hù bǔ	二	complementary; to complement each other
互访	hù fǎng	二	exchange visits
互信	hù xìn	二	mutual trust
互助	hù zhù	二	to help each other
护理	hù lǐ	扌	to nurse; to tend and protect
糊	hú	米	variant of 糊
糊涂	hú tu	米	muddled; silly; confused
花瓣	huā bàn	艹	petal
花卉	huā huì	艹	flowers and plants
花纹	huā wén	艹	decorative design
花样	huā yàng	艹	pattern; way of doing sth; trick
哗变	huá biàn	口	mutiny; rebellion
哗然	huá rán	口	in uproar; commotion; causing a storm of protest
华丽	huá lì	十	gorgeous
华侨	Huá qiáo	十	overseas Chinese; (in a restricted sense) Chinese emigrant who still retains Chinese nationality
华裔	Huá yì	十	ethnic Chinese; non-Chinese citizen of Chinese ancestry
滑冰	huá bīng	氵	to skate; skating
滑稽	huá jī	氵	comical; funny; amusing (old pr. [gǔ jī]); huaji, a form of comedy performance popular in Shanghai, Jiangsu and Zhejiang
滑梯	huá tī	氵	(children's) sliding board; a slide
滑雪	huá xuě	氵	to ski; skiing
化肥	huà féi	匕	fertilizer
化身	huà shēn	匕	incarnation; reincarnation; embodiment (of abstract idea)
化纤	huà xiān	匕	synthetic fiber
化险为夷	huà xiǎn wéi yí	匕	to turn peril into safety (idiom); to avert disaster
化验	huà yàn	匕	chemical examination; to do a lab test
化妆	huà zhuāng	匕	to put on makeup
划时代	huà shí dài	刂	epoch-marking
划算	huá suàn	刂	to calculate; to weigh (pros and cons); to view as profitable
画册	huà cè	田	picture album
画龙点睛	huà lóng diǎn jīng	田	to paint a dragon and dot in the eyes (idiom); fig. to add the vital finishing touch; the crucial point that brings the subject to life; a few words to clinch the point
画蛇添足	huà shé tiān zú	田	lit. draw legs on a snake (idiom); fig. to ruin the effect by adding sth superfluous; to overdo it
画展	huà zhǎn	田	art exhibition
话费	huà fèi	讠	call charge
话筒	huà tǒng	讠	microphone; (telephone) receiver; handset
话语	huà yǔ	讠	words; speech; utterance
怀抱	huái bào	忄	to hug; to cherish; within the bosom (of the family)
怀旧	huái jiù	忄	to feel nostalgic; nostalgia
怀里	huái lǐ	忄	embrace; bosom
怀孕	huái yùn	忄	pregnant; to have conceived; gestation
怀着	huáizhe	忄	Be with
槐树	huái shù	木	locust tree (Sophora japonica)
坏事	huài shì	土	bad thing; misdeed; to ruin things
环球	huán qiú	王	around the world; worldwide
环绕	huán rào	王	to surround; to circle; to revolve around
缓	huǎn	纟	slow; unhurried; sluggish
缓和	huǎn hé	纟	to ease (tension); to alleviate; to moderate
缓缓	huǎn huǎn	纟	slowly; unhurriedly; little by little
缓慢	huǎn màn	纟	slow
幻觉	huàn jué	幺	illusion; hallucination; figment of one's imagination
幻影	huàn yǐng	幺	phantom; mirage
唤起	huàn qǐ	口	to waken (to action); to rouse (the masses); to evoke (attention, recollection etc)
换成	huàn chéng	扌	to exchange (sth) for (sth else); to replace with; to convert into
换取	huàn qǔ	扌	to obtain (sth) in exchange; to exchange (sth) for (sth else)
换位	huàn wèi	扌	to swap places; (logic) conversion; (car maintenance) to rotate (tires)
换言之	huàn yán zhī	扌	in other words
患	huàn	心	to suffer (from illness); to contract (a disease); misfortune
患病	huàn bìng	心	to fall ill
患有	huàn yǒu	心	to contract (an illness); to be afflicted with; to suffer from
焕发	huàn fā	火	to shine; to glow; to irradiate
欢呼	huān hū	欠	to cheer for; to acclaim
欢聚	huān jù	欠	to get together socially; to celebrate; party
欢快	huān kuài	欠	cheerful and lighthearted; lively
欢声笑语	huān shēng xiào yǔ	欠	cheers and laughter
荒	huāng	艹	desolate; shortage; scarce
荒诞	huāng dàn	艹	beyond belief; incredible; preposterous
荒凉	huāng liáng	艹	desolate
荒谬	huāng miù	艹	absurd; ridiculous
慌乱	huāng luàn	忄	frenetic; hurried
慌张	huāng zhāng	忄	flustered; agitated
皇宫	huáng gōng	白	imperial palace
皇后	huáng hòu	白	empress; imperial consort
皇上	huáng shang	白	the emperor; Your majesty the emperor; His imperial majesty
皇室	huáng shì	白	royal family; imperial household; member of the royal family
黄昏	huáng hūn	黄	dusk; evening; nightfall
恍然大悟	huǎng rán dà wù	忄	to suddenly realize; to suddenly see the light
谎话	huǎng huà	讠	lie
谎言	huǎng yán	讠	lie
晃	huǎng	日	variant of 晃
晃荡	huàng dang	日	to rock; to sway; to shake
灰	huī	火	ash; dust; lime
灰尘	huī chén	火	dust
灰心	huī xīn	火	to lose heart; to be discouraged
挥	huī	扌	to wave; to brandish; to command
辉煌	huī huáng	⺌	splendid; glorious
回归	huí guī	囗	to return to; to retreat; regression (statistics)
回扣	huí kòu	囗	brokerage; a commission paid to a middleman; euphemism for a bribe
回馈	huí kuì	囗	to repay a favor; to give back; feedback
回落	huí luò	囗	to fall back; to return to low level after a rise (in water level, price etc)
回升	huí shēng	囗	to rise again after a fall; to pick up; rally (stock market etc)
回首	huí shǒu	囗	to turn around; to look back; (fig.) to recall the past
回味	huí wèi	囗	to call to mind and ponder over; aftertaste
回想	huí xiǎng	囗	to recall; to recollect; to think back
回忆录	huí yì lù	囗	memoir
悔恨	huǐ hèn	忄	remorse; repentance
毁坏	huǐ huài	殳	to damage; to devastate; to vandalize
毁灭	huǐ miè	殳	to perish; to ruin; to destroy
汇合	huì hé	氵	confluence; to converge; to join
汇集	huì jí	氵	to collect; to compile; to converge
汇聚	huì jù	氵	convergence; to come together
会场	huì chǎng	人	meeting place; place where people gather
会面	huì miàn	人	to meet with; meeting
会晤	huì wù	人	to meet; meeting; conference
会意	huì yì	人	combined ideogram (one of the Six Methods 六书 of forming Chinese characters); Chinese character that combines the meanings of existing elements; also known as joint ideogram or associative compound
会诊	huì zhěn	人	consultation (medical); to meet for diagnosis; (by extension) consultation of different specialists
绘声绘色	huì shēng huì sè	纟	vivid and colorful (idiom); true to life; lively and realistic
贿赂	huì lù	贝	to bribe; a bribe
昏迷	hūn mí	日	to lose consciousness; to be in a coma; stupor
婚纱	hūn shā	女	wedding dress
婚姻	hūn yīn	女	matrimony; wedding; marriage
浑身	hún shēn	氵	all over; from head to foot
魂	hún	鬼	old variant of 魂
混凝土	hùn níng tǔ	氵	concrete
混淆	hùn xiáo	氵	to obscure; to confuse; to mix up
混浊	hùn zhuó	氵	turbid; muddy; dirty
豁	huá	谷	to play Chinese finger-guessing game
豁出去	huō chu qu	谷	to throw caution to the wind; to press one's luck; to go for broke
豁达	huò dá	谷	optimistic; sanguine; generous
活儿	huó r	氵	work; (lots of) things to do
活该	huó gāi	氵	(coll.) serve sb right; deservedly; ought
活期	huó qī	氵	(banking) current (account); checking (account); demand (deposit etc)
火暴	huǒ bào	火	variant of 爆
火锅	huǒ guō	火	hotpot
火候	huǒ hou	火	heat control; (fig.) mastery; (fig.) crucial moment
火花	huǒ huā	火	spark; sparkle
火炬	huǒ jù	火	(flaming) torch
火辣辣	huǒ là là	火	painful heat; scorching; painful heat
火热	huǒ rè	火	fiery; burning; fervent
火山	huǒ shān	火	volcano
火速	huǒ sù	火	at top speed; at a tremendous lick
火焰	huǒ yàn	火	blaze; flame
火药	huǒ yào	火	gunpowder
伙食	huǒ shí	亻	food; meals
或多或少	huò duō huò shǎo	戈	more or less
货币	huò bì	贝	currency; monetary; money
货车	huò chē	贝	truck; van; freight wagon
货物	huò wù	贝	goods; commodity; merchandise
货运	huò yùn	贝	freight transport; cargo; transported goods
获胜	huò shèng	艹	victorious; to win; to triumph
获悉	huò xī	艹	to learn of sth; to find out; to get news
祸害	huò hài	礻	disaster; harm; scourge
霍乱	huò luàn	雨	cholera
讥笑	jī xiào	讠	to sneer
饥饿	jī è	饣	hunger; starvation; famine
机舱	jī cāng	木	cabin of a plane
机动	jī dòng	木	locomotive; motorized; power-driven
机灵	jī ling	木	clever; quick-witted
机密	jī mì	木	secret; classified (information)
机智	jī zhì	木	quick-witted; resourceful
肌肤	jī fū	⺼	skin; flesh; fig. close physical relationship
迹象	jì xiàng	辶	sign; indication; mark; indicator
积	jī	禾	to amass; to accumulate; to store
积淀	jī diàn	禾	deposits accumulated over long periods; fig. valuable experience, accumulated wisdom
积蓄	jī xù	禾	to save; to put aside; savings
基本功	jī běn gōng	土	basic skills; fundamentals
基层	jī céng	土	basic level; grassroots unit; basement layer
基因	jī yīn	土	gene (loanword)
基于	jī yú	土	because of; on the basis of; in view of
基准	jī zhǔn	土	(surveying) datum; standard; criterion; benchmark
畸形	jī xíng	田	deformity; abnormality
激发	jī fā	氵	to arouse; to stimulate; (physics) to excite
激光	jī guāng	氵	laser
激化	jī huà	氵	to intensify
激活	jī huó	氵	to activate
激励	jī lì	氵	to encourage; to urge; motivation
激起	jī qǐ	氵	to arouse; to evoke; to cause
激素	jī sù	氵	hormone
及	jí	又	and; to reach; up to
及其	jí qí	又	(conjunction linking two nouns) and its ...; and their ...; and his ...; and her ...
及早	jí zǎo	又	at the earliest possible time; as soon as possible
吉普	Jí pǔ	口	Jeep (car brand)
吉他	jí tā	口	guitar (loanword)
吉祥物	jí xiáng wù	口	mascot
级别	jí bié	纟	(military) rank; level; grade
即	jí	卩	namely; that is; i.e.
即便	jí biàn	卩	even if; even though; right away
即可	jí kě	卩	equivalent to 就可以; can then (do sth); can immediately (do sth)
极度	jí dù	木	extremely
极力	jí lì	木	to make a supreme effort; at all costs
极少数	jí shǎo shù	木	extremely few; a small minority
极为	jí wéi	木	extremely; exceedingly
极限	jí xiàn	木	limit; extreme boundary
急剧	jí jù	心	rapid; sudden
急迫	jí pò	心	urgent; pressing; imperative
急性	jí xìng	心	acute
急需	jí xū	心	to urgently need; urgent need
急于	jí yú	心	eager to; in a hurry to
急诊	jí zhěn	心	to give or receive urgent medical treatment; emergency treatment (at a hospital emergency department, or from a doctor on a house call)
急转弯	jí zhuǎn wān	心	to make a sudden turn
脊梁	jǐ liáng	⺼	backbone; spine; Taiwan pr. [jǐ liang]
棘手	jí shǒu	木	thorny (problem); intractable
集会	jí huì	隹	to gather; assembly; meeting
集结	jí jié	隹	to assemble; to concentrate; to mass
集邮	jí yóu	隹	stamp collecting; philately
集装箱	jí zhuāng xiāng	隹	container (for shipping)
集资	jí zī	隹	to raise money; to accumulate funds
嫉妒	jí dù	女	to be jealous of; to envy
几率	jī lǜ	几	probability; odds
挤压	jǐ yā	扌	to squeeze; to press; to extrude
计	jì	讠	to calculate; to compute; to count
计策	jì cè	讠	stratagem
计较	jì jiào	讠	to bother about; to haggle; to bicker
计时	jì shí	讠	to measure time; to time; to reckon by time
记号	jì hao	讠	mark; symbol; notation
记忆犹新	jì yì yóu xīn	讠	to remain fresh in one's memory (idiom)
纪录片	jì lù piàn	纟	newsreel; documentary (film or TV program)
纪念碑	jì niàn bēi	纟	monument
纪念馆	jì niàn guǎn	纟	memorial hall; commemorative museum
纪念日	jì niàn rì	纟	day of commemoration; memorial day
纪实	jì shí	纟	record of actual events; documentary (factual rather than fictional)
忌	jì	心	to be jealous of; fear; dread
忌讳	jì huì	心	taboo; to avoid as taboo; to abstain from
忌口	jì kǒu	心	abstain from certain food (as when ill); avoid certain foods; be on a diet
技艺	jì yì	扌	skill; art
剂	jì	刂	dose (medicine)
继	jì	纟	to continue; to follow after; to go on with
继而	jì ér	纟	then; afterwards
继父	jì fù	纟	stepfather
继母	jì mǔ	纟	stepmother
寂静	jì jìng	宀	quiet
寂寞	jì mò	宀	lonely; lonesome; (of a place) quiet
寄托	jì tuō	宀	to entrust (to sb); to place (one's hope, energy etc) in; a thing in which you invest (your hope, energy etc)
祭	jì	示	to offer a sacrifice to (gods or ancestors); memorial ceremony; (in classical novels) to recite an incantation to activate a magic weapon
祭奠	jì diàn	示	to offer sacrifices (to one's ancestors); to hold or attend a memorial service
祭祀	jì sì	示	to offer sacrifices to the gods or ancestors
加紧	jiā jǐn	力	to intensify; to speed up; to step up
加剧	jiā jù	力	to intensify
加深	jiā shēn	力	to deepen
加重	jiā zhòng	力	to make heavier; to emphasize; (of an illness etc) to become more serious
佳节	jiā jié	亻	festive day; holiday
家伙	jiā huo	宀	variant of 伙
家家户户	jiā jiā hù hù	宀	each and every family (idiom); every household
家教	jiā jiào	宀	family education; upbringing; to bring sb up
家境	jiā jìng	宀	family financial situation; family circumstances
家禽	jiā qín	宀	poultry; domestic fowl
家用	jiā yòng	宀	home-use; domestic; family expenses
家喻户晓	jiā yù hù xiǎo	宀	understood by everyone (idiom); well known; a household name
家政	jiā zhèng	宀	housekeeping
家族	jiā zú	宀	family; clan
嘉年华	jiā nián huá	口	carnival (loanword)
假定	jiǎ dìng	亻	to assume; to suppose; supposed
假冒	jiǎ mào	亻	to impersonate; to pose as (someone else); to counterfeit
假设	jiǎ shè	亻	to suppose; to presume; to assume
假使	jiǎ shǐ	亻	if; in case; suppose
假装	jiǎ zhuāng	亻	to feign; to pretend
价位	jià wèi	亻	price level
价值观	jià zhí guān	亻	system of values
驾	jià	马	to harness; to draw (a cart etc); to drive
驾车	jià chē	马	to drive a vehicle
驾驭	jià yù	马	to urge on (of horse); to drive; to steer
架势	jià shi	木	attitude; position (on an issue etc)
架子	jià zi	木	shelf; frame; stand
嫁	jià	女	(of a woman) to marry; to marry off a daughter; to shift (blame etc)
嫁妆	jià zhuang	女	dowry
奸诈	jiān zhà	女	treachery; devious; a rogue
尖端	jiān duān	小	sharp pointed end; the tip; the cusp
尖锐	jiān ruì	小	sharp; intense; penetrating
坚持不懈	jiān chí bù xiè	土	to persevere unremittingly (idiom); to keep going until the end
坚韧	jiān rèn	土	tough and durable; tenacious
坚实	jiān shí	土	firm and substantial; solid
坚守	jiān shǒu	土	to hold fast to; to stick to
坚信	jiān xìn	土	to believe firmly; without any doubt
坚硬	jiān yìng	土	hard; solid
歼灭	jiān miè	歹	to wipe out; to crush; to annihilate
间谍	jiàn dié	门	spy
间断	jiàn duàn	门	disconnected; interrupted; suspended
间隔	jiàn gé	门	gap; interval; compartment
间隙	jiàn xì	门	interval; gap; clearance
肩膀	jiān bǎng	⺼	shoulder
肩负	jiān fù	⺼	to shoulder (a burden); to bear; to suffer (a disadvantage)
艰巨	jiān jù	又	arduous; terrible (task); very difficult
艰苦奋斗	jiān kǔ fèn dòu	又	to struggle arduously
艰险	jiān xiǎn	又	difficult and dangerous; hardships and perils
艰辛	jiān xīn	又	hardships; arduous; difficult
兼	jiān	丷	double; twice; simultaneous
兼顾	jiān gù	丷	to attend simultaneously to two or more things; to balance (career and family, family and education etc)
兼任	jiān rèn	丷	to hold several jobs at once; concurrent post; working part-time
兼容	jiān róng	丷	compatible
兼职	jiān zhí	丷	to hold concurrent posts; concurrent job; moonlighting
监察	jiān chá	皿	to supervise; to control
监管	jiān guǎn	皿	to oversee; to take charge of; to supervise
监护	jiān hù	皿	to act as a guardian
监控	jiān kòng	皿	to monitor
监视	jiān shì	皿	to monitor; to keep a close watch over; surveillance
监狱	jiān yù	皿	prison
煎	jiān	灬	to pan fry; to sauté
拣	jiǎn	扌	to choose; to pick; to sort out
减免	jiǎn miǎn	冫	to reduce or waive (taxes, punishment, rent, tuition etc)
减弱	jiǎn ruò	冫	to weaken; to diminish
减速	jiǎn sù	冫	to reduce speed; to slow down; to take it easy
减压	jiǎn yā	冫	to reduce pressure; to relax
检察	jiǎn chá	木	to inspect; (law) to prosecute; to investigate
检讨	jiǎn tǎo	木	to examine or inspect; self-criticism; review
简称	jiǎn chēng	⺮	to be abbreviated to; abbreviation; short form
简短	jiǎn duǎn	⺮	brief (statement, summary etc); briefly; brevity
简化	jiǎn huà	⺮	to simplify
简洁	jiǎn jié	⺮	concise; succinct; pithy
简陋	jiǎn lòu	⺮	simple and crude
简体字	jiǎn tǐ zì	⺮	simplified Chinese character, as opposed to traditional Chinese character 繁体字
简要	jiǎn yào	⺮	concise; brief
简易	jiǎn yì	⺮	simple and easy; simplistic; simplicity
见解	jiàn jiě	见	opinion; view; understanding
见钱眼开	jiàn qián yǎn kāi	见	to open one's eyes wide at the sight of profit (idiom); thinking of nothing but personal gain; money-grubbing
见仁见智	jiàn rén jiàn zhì	见	opinions differ (idiom)
见识	jiàn shi	见	to gain first-hand knowledge of sth; to experience for oneself; knowledge
见外	jiàn wài	见	to treat sb with the formal courtesy accorded to a host or a guest
见效	jiàn xiào	见	to have the desired effect
见义勇为	jiàn yì yǒng wéi	见	to see what is right and act courageously (idiom, from Analects); to stand up bravely for the truth; acting heroically in a just cause
见证	jiàn zhèng	见	to be witness to; witness; evidence
建交	jiàn jiāo	廴	to establish diplomatic relations
建树	jiàn shù	廴	to make a contribution; to establish; to found
建筑师	jiàn zhù shī	廴	architect
建筑物	jiàn zhù wù	廴	building; structure; edifice
贱	jiàn	贝	inexpensive; lowly; despicable
健美	jiàn měi	亻	healthy and beautiful; to do fitness exercises; abbr. for 健美运动
健壮	jiàn zhuàng	亻	robust; healthy; sturdy
溅	jiàn	氵	to splash
鉴别	jiàn bié	金	to differentiate; to distinguish
鉴赏	jiàn shǎng	金	to appreciate (as a connoisseur)
鉴于	jiàn yú	金	in view of; seeing that; considering
姜	jiāng	女	variant of 姜
僵	jiāng	亻	rigid; deadlock; stiff (corpse)
僵化	jiāng huà	亻	to become rigid
僵局	jiāng jú	亻	impasse; deadlock
讲解	jiǎng jiě	讠	to explain
讲述	jiǎng shù	讠	to talk about; to narrate; to give an account
讲学	jiǎng xué	讠	to lecture (on branch of learning)
奖杯	jiǎng bēi	大	trophy cup
奖牌	jiǎng pái	大	medal (awarded as a prize)
奖品	jiǎng pǐn	大	award; prize
奖项	jiǎng xiàng	大	award; prize
降临	jiàng lín	阝	to descend; to arrive; to come
交叉	jiāo chā	亠	to cross; to intersect; to overlap
交锋	jiāo fēng	亠	to cross swords; to have a confrontation (with sb)
交付	jiāo fù	亠	to hand over; to deliver
交集	jiāo jí	亠	(of diverse emotions) to occur simultaneously; to intermingle; common ground; points of commonality; overlap; connection; interaction; dealings
交接	jiāo jiē	亠	(of two things) to come into contact; to meet; to hand over to
交界	jiāo jiè	亠	common boundary; common border
交纳	jiāo nà	亠	to pay (taxes or dues)
交情	jiāo qing	亠	friendship; friendly relations
交涉	jiāo shè	亠	to negotiate (with); to have dealings (with)
交谈	jiāo tán	亠	to discuss; to converse; chat; discussion
交替	jiāo tì	亠	to replace; alternately; in turn
交头接耳	jiāo tóu jiē ěr	亠	to whisper to one another's ear
交响乐	jiāo xiǎng yuè	亠	symphony
郊外	jiāo wài	阝	outskirts
郊游	jiāo yóu	阝	to go for an outing; to go on an excursion
娇惯	jiāo guàn	女	to pamper; to coddle; to spoil
娇气	jiāo qì	女	delicate; squeamish; finicky
浇	jiāo	氵	to pour liquid; to irrigate (using waterwheel); to water
胶囊	jiāo náng	⺼	(pharm.) capsule
胶片	jiāo piàn	⺼	(photographic) film
焦	jiāo	灬	burnt; scorched; charred
焦急	jiāo jí	灬	anxiety; anxious
焦距	jiāo jù	灬	focal length; focal distance
焦虑	jiāo lǜ	灬	anxious; worried; apprehensive
焦躁	jiāo zào	灬	fretful; impatient
礁石	jiāo shí	石	reef
角落	jiǎo luò	角	nook; corner
角逐	jué zhú	角	to tussle; to contend; to contest
狡猾	jiǎo huá	犭	crafty; cunning; sly
绞	jiǎo	纟	to twist (strands into a thread); to entangle; to wring
矫正	jiǎo zhèng	矢	to correct; to rectify (e.g. a physical defect such as hearing or vision); to cure
搅	jiǎo	扌	to disturb; to annoy; to mix
搅拌	jiǎo bàn	扌	to stir; to agitate
缴	jiǎo	纟	to hand in; to hand over; to seize
缴费	jiǎo fèi	纟	to pay a fee
缴纳	jiǎo nà	纟	to pay (taxes etc)
叫板	jiào bǎn	口	to signal the musicians (in Chinese opera, by prolonging a spoken word before attacking a song); (coll.) to challenge
叫好	jiào hǎo	口	to applaud; to cheer
轿车	jiào chē	车	enclosed carriage for carrying passengers; motor carriage; car or bus
较劲	jiào jìn	车	to match one's strength with; to compete; more competitive
较量	jiào liàng	车	to pit oneself against sb; to compete with sb; contest
教科书	jiào kē shū	攵	textbook
教条	jiào tiáo	攵	doctrine; dogma; creed
教养	jiào yǎng	攵	to educate; to bring up; to nurture; upbringing; breeding; culture
阶层	jiē céng	阝	social class
阶级	jiē jí	阝	(social) class
阶梯	jiē tī	阝	flight of steps; (fig.) stepping stone; way to reach the goal of
皆	jiē	白	all; each and every; in all cases
接班	jiē bān	扌	to take over (from those working the previous shift); to take over (in a leadership role etc); to succeed sb
接班人	jiē bān rén	扌	successor
接二连三	jiē èr lián sān	扌	one after another (idiom); in quick succession
接轨	jiē guǐ	扌	railtrack connection; to integrate into sth; to dock
接济	jiē jì	扌	to give material assistance to
接见	jiē jiàn	扌	to receive sb; to grant an interview
接力	jiē lì	扌	relay
接纳	jiē nà	扌	to admit (to membership)
接手	jiē shǒu	扌	to take over (duties etc); catcher (baseball etc)
接送	jiē sòng	扌	to pick up and drop off; to ferry back and forth
接替	jiē tì	扌	to replace; to take over (a position or post)
接听	jiē tīng	扌	to answer the phone
接通	jiē tōng	扌	to connect; to put through
揭发	jiē fā	扌	to expose; to bring to light; to disclose
揭露	jiē lù	扌	to expose; to unmask; to ferret out
揭示	jiē shì	扌	to show; to make known
揭晓	jiē xiǎo	扌	to announce publicly; to publish; to make known
节俭	jié jiǎn	艹	frugal; economical
节气	jié qi	艹	solar term
节水	jié shuǐ	艹	to save water
节衣缩食	jié yī suō shí	艹	to save on food and clothing (idiom); to live frugally
劫	jié	力	variant of 劫
劫持	jié chí	力	to kidnap; to hijack; to abduct
洁净	jié jìng	氵	clean; to cleanse
结冰	jié bīng	纟	to freeze
结晶	jié jīng	纟	to crystallize; crystallization; crystal
结局	jié jú	纟	conclusion; ending
结识	jié shí	纟	to get to know sb; to meet sb for the first time
结尾	jié wěi	纟	ending; coda; to wind up
截	jié	戈	to cut off (a length); to stop; to intercept
截然不同	jié rán bù tóng	戈	entirely different; different as black and white
竭尽全力	jié jìn quán lì	立	to spare no effort (idiom); to do one's utmost
竭力	jié lì	立	to do one's utmost
解答	jiě dá	角	to solve (a problem); to resolve (a difficulty); to provide an answer
解读	jiě dú	角	to decipher; to decode; to interpret
解雇	jiě gù	角	to fire; to sack; to dismiss
解救	jiě jiù	角	to rescue; to help out of difficulties; to save the situation
解剖	jiě pōu	角	to dissect (an animal); to analyze; anatomy
解散	jiě sàn	角	to dissolve; to disband
解体	jiě tǐ	角	to break up into components; to disintegrate; to collapse
解脱	jiě tuō	角	to untie; to free; to absolve of
解围	jiě wéi	角	to lift a siege; to help sb out of trouble or embarrassment
解析	jiě xī	角	to analyze; to resolve; (math.) analysis
介入	jiè rù	人	to intervene; to get involved
介意	jiè yì	人	to care about; to take offense; to mind
介于	jiè yú	人	between; intermediate; to lie between
戒备	jiè bèi	戈	to take precautions; to guard against (emergency)
戒烟	jiè yān	戈	to give up smoking
戒指	jiè zhi	戈	(finger) ring
届时	jiè shí	尸	when the time comes; at the scheduled time
界定	jiè dìng	田	definition; to delimit
界线	jiè xiàn	田	limits; bounds; dividing line
界限	jiè xiàn	田	boundary
借口	jiè kǒu	亻	to use as an excuse; excuse; pretext
借条	jiè tiáo	亻	receipt for a loan; IOU
借用	jiè yòng	亻	to borrow sth for another use; to borrow an idea for one's own use
借助	jiè zhù	亻	to draw support from; with the help of
金属	jīn shǔ	金	metal
金字塔	jīn zì tǎ	金	pyramid (building or structure)
金子	jīn zi	金	gold
津津有味	jīn jīn yǒu wèi	氵	with keen interest (idiom); with great pleasure; with gusto
津贴	jīn tiē	氵	allowance
筋	jīn	⺮	muscle; tendon; veins visible under the skin
仅次于	jǐn cì yú	亻	second only to ...; ranking behind only ...
尽情	jìn qíng	尸	as much as one likes
尽头	jìn tóu	尸	end; extremity; limit
尽早	jǐn zǎo	尸	as early as possible
紧凑	jǐn còu	糸	compact; terse; tight (schedule)
紧接着	jǐn jiē zhe	糸	immediately afterwards; shortly after that
紧迫	jǐn pò	糸	pressing; urgent
紧缺	jǐn quē	糸	in short supply; scarce
紧缩	jǐn suō	糸	(economics) to reduce; to curtail; to cut back
谨慎	jǐn shèn	讠	cautious; prudent
锦旗	jǐn qí	钅	silk banner (as an award or gift)
劲头	jìn tóu	力	enthusiasm; zeal; vigor
近年来	jìn nián lái	辶	for the past few years
进场	jìn chǎng	辶	to enter the venue; to enter the arena; (aviation) to approach the airfield
进程	jìn chéng	辶	course of events; process
进出	jìn chū	辶	to enter or exit; to go through
进出口	jìn chū kǒu	辶	import and export
进度	jìn dù	辶	rate of progress
进而	jìn ér	辶	and then (what follows next)
进修	jìn xiū	辶	to undertake advanced studies; to take a refresher course
晋升	jìn shēng	日	to promote to a higher position
浸泡	jìn pào	氵	to steep; to soak; to immerse
禁不住	jīn bu zhù	示	can't help it; can't bear it
禁忌	jìn jì	示	taboo; contraindication (medicine); to abstain from
禁区	jìn qū	示	restricted area; forbidden region
经	jīng	纟	classics; sacred book; scripture
经度	jīng dù	纟	longitude
经久不息	jīng jiǔ bù xī	纟	prolonged (applause, cheering etc)
经贸	jīng mào	纟	trade
经商	jīng shāng	纟	to trade; to carry out commercial activities; in business
经受	jīng shòu	纟	to undergo (hardship); to endure; to withstand
茎	jīng	艹	stalk; stem
荆棘	jīng jí	刂	thistles and thorns; brambles; thorny undergrowth
惊	jīng	忄	to startle; to be frightened; to be scared
惊诧	jīng chà	忄	to be surprised; to be amazed; to be stunned
惊慌	jīng huāng	忄	to panic; to be alarmed
惊慌失措	jīng huāng shī cuò	忄	to lose one's head out of fear (idiom)
惊奇	jīng qí	忄	to be amazed; to be surprised; to wonder
惊叹	jīng tàn	忄	to exclaim in admiration; a gasp of surprise
惊天动地	jīng tiān dòng dì	忄	world-shaking (idiom)
惊险	jīng xiǎn	忄	perilous; touch-and-go; nerve-racking; suspenseful
惊心动魄	jīng xīn dòng pò	忄	(idiom) heart-stopping; hair-raising; breathtaking
惊醒	jīng xǐng	忄	to rouse; to be woken by sth; to wake with a start
惊讶	jīng yà	忄	amazed; astonished; to surprise
晶莹	jīng yíng	日	sparkling and translucent
兢兢业业	jīng jīng yè yè	儿	(idiom) conscientious; assiduous
精打细算	jīng dǎ xì suàn	米	meticulous planning and careful accounting (idiom)
精华	jīng huá	米	best feature; most important part of an object; quintessence
精简	jīng jiǎn	米	to simplify; to reduce
精练	jīng liàn	米	(textiles) to scour; to degum (silk); variant of 精炼
精妙	jīng miào	米	exquisite; fine and delicate (usu. of works of art)
精明	jīng míng	米	astute; shrewd; smart
精疲力竭	jīng pí lì jié	米	spirit weary, strength exhausted (idiom); spent; drained; washed out
精确	jīng què	米	accurate; precise
精神病	jīng shén bìng	米	mental disorder; psychosis
精髓	jīng suǐ	米	marrow; pith; quintessence
精通	jīng tōng	米	to be proficient in; to master (a subject)
精细	jīng xì	米	fine; meticulous; careful
精心	jīng xīn	米	with utmost care; fine; meticulous
精益求精	jīng yì qiú jīng	米	to perfect sth that is already outstanding (idiom); constantly improving
精英	jīng yīng	米	cream; elite; essence
精致	jīng zhì	米	delicate; fine; exquisite
颈部	jǐng bù	页	neck
景观	jǐng guān	日	landscape
景区	jǐng qū	日	scenic area
警车	jǐng chē	言	police car
警官	jǐng guān	言	constable; police officer
警惕	jǐng tì	言	to be on the alert; vigilant; alert
警钟	jǐng zhōng	言	alarm bell
净化	jìng huà	冫	to purify
竞技	jìng jì	立	competition of skill (e.g. sports); athletics tournament
竞相	jìng xiāng	立	competitive; eagerly; to vie
竞选	jìng xuǎn	立	to take part in an election; to run for office
竟	jìng	立	unexpectedly; actually; to go so far as to
竟敢	jìng gǎn	立	to have the impertinence; to have the cheek to
敬	jìng	攵	(bound form) respectful; to respect; to offer politely
敬爱	jìng ài	攵	to respect and love; to hold in high esteem
敬而远之	jìng ér yuǎn zhī	攵	to show respect from a distance (idiom); to remain at a respectful distance
敬酒	jìng jiǔ	攵	to toast; to propose a toast
敬礼	jìng lǐ	攵	to salute; salute
敬佩	jìng pèi	攵	to esteem; to admire
敬请	jìng qǐng	攵	please (do sth) (deferential form)
敬业	jìng yè	攵	dedicated to one's work
敬意	jìng yì	攵	respect; esteem; high regard
敬重	jìng zhòng	攵	to respect deeply; to revere; to esteem
境地	jìng dì	土	circumstances
境界	jìng jiè	土	boundary; state; realm
境内	jìng nèi	土	within the borders; internal (to a country, province, city etc); domestic
境外	jìng wài	土	outside (a country's) borders
境遇	jìng yù	土	circumstance
静止	jìng zhǐ	青	still; immobile; static
窘迫	jiǒng pò	穴	poverty-stricken; very poor; hard-pressed
纠缠	jiū chán	纟	to be in a tangle; to nag
揪	jiū	扌	to seize; to clutch; to grab firmly and pull
久违	jiǔ wéi	丿	(haven't done sth) for a long time; a long time since we last met
久仰	jiǔ yǎng	丿	honorific: I've long looked forward to meeting you.; It's an honor to meet you at last.
酒精	jiǔ jīng	酉	alcohol; ethanol CH3CH2OH; ethyl alcohol
酒楼	jiǔ lóu	酉	restaurant
救护车	jiù hù chē	攵	ambulance
救济	jiù jì	攵	emergency relief; to help the needy with cash or goods
救治	jiù zhì	攵	to provide critical care (to a patient or a diseased plant)
就餐	jiù cān	尢	to dine
就地	jiù dì	尢	locally; on the spot
就读	jiù dú	尢	to go to school
就近	jiù jìn	尢	nearby; in a close neighborhood
就任	jiù rèn	尢	to take office; to assume a post
就医	jiù yī	尢	to receive medical treatment
就诊	jiù zhěn	尢	to see a doctor; to seek medical advice
就职	jiù zhí	尢	to take office; to assume a post
就座	jiù zuò	尢	to take a seat
舅舅	jiù jiu	臼	mother's brother; maternal uncle (informal)
居高临下	jū gāo lín xià	户	lit. to be in a high location, overlooking the scene below (idiom); fig. to occupy a commanding position; to assume a haughty attitude
居民楼	jū mín lóu	户	apartment building; residential tower
拘留	jū liú	扌	to detain (a prisoner); to keep sb in custody
拘束	jū shù	扌	to restrict; to restrain; constrained
鞠躬	jū gōng	革	to bow; (literary) to bend down
局部	jú bù	尸	part; local
局势	jú shì	尸	situation; state (of affairs)
局限	jú xiàn	尸	variant of 限
菊花	jú huā	艹	chrysanthemum; (slang) anus
橘子	jú zi	木	tangerine
沮丧	jǔ sàng	氵	dispirited; dejected; dismayed
举报	jǔ bào	丶	to report (malefactors to the police); to denounce
举措	jǔ cuò	丶	move; act; measure
举例	jǔ lì	丶	to give an example
举世闻名	jǔ shì wén míng	丶	world-famous (idiom)
举世无双	jǔ shì wú shuāng	丶	unrivaled (idiom); world number one; unique; unequaled
举世瞩目	jǔ shì zhǔ mù	丶	to receive worldwide attention
举一反三	jǔ yī fǎn sān	丶	to raise one and infer three; to deduce many things from one case (idiom)
举止	jǔ zhǐ	丶	bearing; manner; mien
举重	jǔ zhòng	丶	to lift weights; weight-lifting (sports)
巨额	jù é	匚	large sum (of money); a huge amount
巨人	jù rén	匚	giant
巨头	jù tóu	匚	tycoon; magnate; big player (including company, country, school etc)
巨星	jù xīng	匚	(astronomy) giant star; (fig.) superstar (of opera, basketball etc)
巨型	jù xíng	匚	giant; enormous
剧烈	jù liè	刂	violent; acute; severe; fierce
剧目	jù mù	刂	theatrical piece (play or opera); repertoire; list of plays or operas
剧情	jù qíng	刂	story line; plot; drama (genre)
剧团	jù tuán	刂	theatrical troupe
剧院	jù yuàn	刂	theater
剧组	jù zǔ	刂	cast and crew; performers and production team
据此	jù cǐ	扌	according to this; on the ground of the above; (formally introduces reported speech in writing)
据悉	jù xī	扌	according to reports; it is reported (that)
距	jù	足	at a distance of; distance; to be apart
锯	jū	钅	variant of 锔
聚集	jù jí	耳	to assemble; to gather
聚精会神	jù jīng huì shén	耳	to concentrate one's attention (idiom)
捐献	juān xiàn	扌	to donate; to contribute; donation
卷入	juǎn rù	㔾	to be drawn into; to be involved in
卷子	juǎn zi	㔾	steamed roll; spring roll
决议	jué yì	冫	a resolution; to pass a resolution
诀别	jué bié	讠	to bid farewell; to part (usually with little hope of meeting again)
诀窍	jué qiào	讠	secret; trick; knack
绝技	jué jì	纟	consummate skill; supreme feat; tour-de-force
绝缘	jué yuán	纟	to have no contact with; to be cut off from; (electricity) to insulate
绝招	jué zhāo	纟	unique skill; unexpected tricky move (as a last resort); masterstroke
觉醒	jué xǐng	见	to awaken; to come to realize; awakened to the truth
倔	jué	亻	used in 倔强
倔强	jué jiàng	亻	stubborn; obstinate; unbending
崛起	jué qǐ	山	to rise abruptly (to a towering position); to tower over; to spring up
爵士	jué shì	爫	knight; Sir; (loanword) jazz
嚼	jiáo	口	to chew; also pr. [jué]
军官	jūn guān	车	officer (military)
君子	jūn zǐ	口	nobleman; person of noble character
均衡	jūn héng	土	equal; balanced; harmony
均匀	jūn yún	土	even; well-distributed; homogeneous
俊	jùn	亻	old variant of 俊
俊俏	jùn qiào	亻	attractive and intelligent; charming; elegant
骏马	jùn mǎ	马	fine horse; steed
竣工	jùn gōng	立	to complete a project
卡车	kǎ chē	卜	truck
卡片	kǎ piàn	卜	card
卡通	kǎ tōng	卜	cartoon (loanword)
卡子	qiǎ zi	卜	clip; hair fastener; checkpoint
开办	kāi bàn	廾	to open; to start (a business etc); to set up
开采	kāi cǎi	廾	to extract (ore or other resource from a mine); to exploit; to mine
开场	kāi chǎng	廾	to begin; to open; to start
开场白	kāi chǎng bái	廾	prologue of play; opening remarks; preamble (of speeches, articles etc)
开除	kāi chú	廾	to expel (a member of an organization); to fire (an employee)
开动	kāi dòng	廾	to start; to set in motion; to move
开发区	kāi fā qū	廾	development zone
开发商	kāi fā shāng	廾	developer (of real estate, a commercial product etc)
开工	kāi gōng	廾	to begin work (of a factory or engineering operation); to start a construction job
开垦	kāi kěn	廾	to clear a wild area for cultivation; to put under the plow
开口	kāi kǒu	廾	to open one's mouth; to start to talk
开阔	kāi kuò	廾	wide; open (spaces); to open up
开朗	kāi lǎng	廾	spacious and well-lit; open and clear; (of character) optimistic
开辟	kāi pì	廾	to open up; to set up; to establish
开启	kāi qǐ	廾	to open; to start; (computing) to enable
开枪	kāi qiāng	廾	to open fire; to shoot a gun
开拓	kāi tuò	廾	to break new ground (for agriculture); to open up (a new seam); to develop (border regions)
开天辟地	kāi tiān pì dì	廾	to split heaven and earth apart (idiom); refers to the Pangu 盘古 creation myth
开销	kāi xiāo	廾	to pay (expenses); expenses; (old) to dismiss (an employee)
开张	kāi zhāng	廾	to open a business; first transaction of a business day
开支	kāi zhī	廾	expenditures; expenses; to spend money
凯歌	kǎi gē	几	triumphal hymn; victory song; paean
楷模	kǎi mó	木	model; example
刊登	kān dēng	刂	to carry a story; to publish (in a newspaper or magazine)
刊物	kān wù	刂	publication
勘探	kān tàn	力	to explore; to survey; to prospect (for oil etc)
堪称	kān chēng	土	can be rated as; can be said to be
侃大山	kǎn dà shān	亻	to chatter idly; to gossip; to boast or brag
砍	kǎn	石	to chop; to cut down; to throw sth at sb
看得出	kàn de chū	目	can see; can tell
看护	kān hù	目	to nurse; to look after; to watch over
看热闹	kàn rè nao	目	to enjoy watching a bustling scene; to go where the crowds are
看似	kàn sì	目	to look as if; to seem
看台	kàn tái	目	terrace; spectator's grandstand; viewing platform
看样子	kàn yàng zi	目	it seems; it looks as if
看中	kàn zhòng	目	to have a preference for; to fancy; to choose after consideration
看重	kàn zhòng	目	to regard as important; to value
慷慨	kāng kǎi	忄	vehement; fervent; generous; magnanimous
扛	gāng	扌	to raise aloft with both hands; (of two or more people) to carry sth together
抗衡	kàng héng	扌	to compete with; to vie with; to counter
抗拒	kàng jù	扌	to resist; to defy; to oppose
抗生素	kàng shēng sù	扌	antibiotic
抗争	kàng zhēng	扌	to resist; to make a stand and fight (against)
考量	kǎo liáng	耂	to consider; to give serious consideration to sth; consideration
烤	kǎo	火	to roast; to bake; to broil
靠拢	kào lǒng	非	to draw close to
苛刻	kē kè	艹	harsh; severe; demanding
科幻	kē huàn	禾	science fiction; abbr. for 科学幻想
科目	kē mù	禾	academic subject; field of study
科普	kē pǔ	禾	(attributive) popular science; (coll.) to explain in layperson's terms; abbr. for 科学普及
磕	kē	石	to tap; to knock (against sth hard); to knock (mud from boots, ashes from a pipe etc)
壳	qiào	士	shell; carapace; crust (earth's crust etc)
可悲	kě bēi	口	lamentable
可不是	kě bu shì	口	that's just the way it is; exactly!
可乘之机	kě chéng zhī jī	口	an opportunity that someone (usually a villain or adversary) can exploit
可耻	kě chǐ	口	shameful; disgraceful; ignominious
可恶	kě wù	口	repulsive; vile; hateful
可歌可泣	kě gē kě qì	口	lit. you can sing or you can cry (idiom); fig. deeply moving; happy and sad; inspiring and tragic
可观	kě guān	口	considerable; impressive; significant
可贵	kě guì	口	to be treasured; praiseworthy
可口	kě kǒu	口	tasty; to taste good
可谓	kě wèi	口	it could even be said
可想而知	kě xiǎng ér zhī	口	it is obvious that...; as one can well imagine...
可笑	kě xiào	口	funny; ridiculous
可信	kě xìn	口	trustworthy
可行	kě xíng	口	feasible
可疑	kě yí	口	suspicious; dubious
克隆	kè lóng	儿	clone (loanword)
克制	kè zhì	儿	to restrain; to control; restraint
刻苦	kè kǔ	刂	hardworking; assiduous
刻意	kè yì	刂	intentionally; deliberately; purposely; painstakingly; meticulously
刻舟求剑	kè zhōu qiú jiàn	刂	lit. a notch on the side of a boat to locate a sword dropped overboard (idiom); fig. an action made pointless by changed circumstances
客房	kè fáng	宀	guest room; room (in a hotel)
客机	kè jī	宀	passenger plane
客流	kè liú	宀	passenger flow; customer flow
客运	kè yùn	宀	passenger transportation; (Tw) intercity bus
恳求	kěn qiú	心	to beg; to beseech; to entreat
啃	kěn	口	to gnaw; to nibble; to bite
坑	kēng	土	pit; depression; hollow; tunnel; hole in the ground; (archaic) to bury alive
空白	kòng bái	穴	blank space
空荡荡	kōng dàng dàng	穴	empty; deserted
空地	kōng dì	穴	air-to-surface (missile)
空难	kōng nàn	穴	air crash; aviation accident or incident
空前	kōng qián	穴	unprecedented
空隙	kòng xì	穴	crack; gap between two objects; gap in time between two events
空想	kōng xiǎng	穴	daydream; fantasy; to fantasize
空虚	kōng xū	穴	hollow; emptiness; meaningless
恐怖	kǒng bù	心	terrible; frightful; frightening
恐慌	kǒng huāng	心	panic; panicky; panic-stricken
恐惧	kǒng jù	心	to be frightened; fear; dread
恐龙	kǒng lóng	心	dinosaur; (old) (slang) ugly person
恐吓	kǒng hè	心	to threaten; to menace
控告	kòng gào	扌	to accuse; to charge; to indict
抠	kōu	扌	to dig out; to pick out (with one's fingers); to carve
口碑	kǒu bēi	口	public praise; public reputation; commonly held opinions
口才	kǒu cái	口	eloquence
口吃	kǒu chī	口	to stammer; to stutter; Taiwan pr. [kǒu jí]
口感	kǒu gǎn	口	mouthfeel; texture (of food)
口径	kǒu jìng	口	bore; caliber; diameter; aperture; (fig.) stance (on an issue); version (of events); account; narrative; line
口令	kǒu lìng	口	oral command; a word of command (used in drilling troops or gymnasts); password (used by sentry)
口气	kǒu qì	口	tone of voice; the way one speaks; manner of expression
口腔	kǒu qiāng	口	oral cavity
口哨	kǒu shào	口	whistle
口水	kǒu shuǐ	口	saliva
口头	kǒu tóu	口	oral; verbal
口味	kǒu wèi	口	a person's preferences; tastes (in food); flavor
口香糖	kǒu xiāng táng	口	chewing gum
口音	kǒu yīn	口	oral speech sounds (linguistics)
口罩	kǒu zhào	口	mask (surgical etc)
口子	kǒu zi	口	hole; opening; cut
扣除	kòu chú	扌	to deduct
扣留	kòu liú	扌	to detain; to arrest; to hold
扣人心弦	kòu rén xīn xián	扌	to excite; to thrill; exciting
扣押	kòu yā	扌	to detain; to hold in custody; to distrain
枯燥	kū zào	木	dry and dull; uninteresting; dry-as-dust
哭泣	kū qì	口	to weep
哭笑不得	kū xiào bù dé	口	lit. not to know whether to laugh or cry (idiom); both funny and extremely embarrassing; between laughter and tears
窟窿	kū long	穴	hole; pocket; cavity
苦力	kǔ lì	艹	bitter work; hard toil; (loanword) coolie, unskilled Chinese laborer in colonial times
苦练	kǔ liàn	艹	to train hard; to practice diligently; hard work
苦难	kǔ nàn	艹	suffering
苦恼	kǔ nǎo	艹	vexed; distressed
苦笑	kǔ xiào	艹	to force a smile; a bitter laugh
苦心	kǔ xīn	艹	painstaking effort; to take a lot of trouble; laborious at pains
酷似	kù sì	酉	to strikingly resemble
夸	kuā	大	used in 克
夸大	kuā dà	大	to exaggerate
夸奖	kuā jiǎng	大	to praise; to applaud; to compliment
夸夸其谈	kuā kuā qí tán	大	to talk big; to sound off; bombastic
夸耀	kuā yào	大	to brag about; to flaunt
夸张	kuā zhāng	大	to exaggerate; overstated; exaggerated
垮	kuǎ	土	to collapse (lit. or fig.)
挎	kuà	扌	to carry (esp. slung over the arm, shoulder or side)
跨国	kuà guó	足	transnational; multinational
跨越	kuà yuè	足	to step across; step over
快捷	kuài jié	忄	quick; fast; nimble
宽敞	kuān chang	宀	spacious; wide
宽泛	kuān fàn	宀	wide-ranging
宽厚	kuān hòu	宀	tolerant; generous; magnanimous
宽容	kuān róng	宀	lenient; tolerant; indulgent
宽恕	kuān shù	宀	to forgive; forgiveness
宽松	kuān sōng	宀	spacious; roomy; uncrowded; (of clothes) loose and comfortable; relaxed; free of worry
款式	kuǎn shì	欠	pattern; style; design
款项	kuǎn xiàng	欠	funds; a sum of money
框	kuàng	木	frame (e.g. door frame); casing; fig. framework
框架	kuàng jià	木	(construction) frame; (fig.) framework
筐	kuāng	⺮	basket
狂欢	kuáng huān	犭	party; carousal; hilarity
狂欢节	kuáng huān jié	犭	carnival
狂热	kuáng rè	犭	zealotry; fanatical; feverish
况且	kuàng qiě	冫	moreover; besides; in addition
旷课	kuàng kè	日	to play truant; to cut classes
矿藏	kuàng cáng	石	mineral resources
亏本	kuī běn	二	to make a loss
亏损	kuī sǔn	二	deficit; (financial) loss
昆虫	kūn chóng	日	insect
捆	kǔn	扌	a bunch; to tie together; bundle
困惑	kùn huò	囗	bewildered; perplexed; confused
困境	kùn jìng	囗	predicament; plight
扩	kuò	扌	to enlarge
扩建	kuò jiàn	扌	to extend (a building, an airport runway etc)
扩散	kuò sàn	扌	to spread; to proliferate; to diffuse
扩张	kuò zhāng	扌	expansion; dilation; to expand (e.g. one's power or influence)
括弧	kuò hú	扌	parenthesis
阔绰	kuò chuò	门	ostentatious; extravagant; liberal with money
拉动	lā dòng	扌	to pull; (fig.) to stimulate (economic activity); to motivate (people to do sth)
拉拢	lā lǒng	扌	to rope in; fig. to involve sb; to entice
拉锁	lā suǒ	扌	zipper
喇叭	lǎ ba	口	horn (automobile etc); loudspeaker; brass wind instrument
腊月	Là yuè	⺼	twelfth lunar month
蜡	là	虫	candle; wax
蜡烛	là zhú	虫	candle
辣椒	là jiāo	辛	hot pepper; chili
啦啦队	lā lā duì	口	cheerleading squad
来宾	lái bīn	木	guest; visitor
来电	lái diàn	木	incoming telephone call (or telegram); to phone in; to send in a telegram; to have an instant attraction to sb
来访	lái fǎng	木	to pay a visit
来回	lái huí	木	to make a round trip; return journey; back and forth
来历	lái lì	木	history; antecedents; origin
来临	lái lín	木	to approach; to come closer
来龙去脉	lái lóng qù mài	木	the rise and fall of the terrain (idiom); (fig.) the whole sequence of events; causes and effects
来年	lái nián	木	next year; the coming year
来源于	lái yuán yú	木	to originate in
拦	lán	扌	to block sb's path; to obstruct; to flag down (a taxi)
栏	lán	木	fence; railing; hurdle
栏杆	lán gān	木	railing; banister
蓝图	lán tú	艹	blueprint
揽	lǎn	扌	to monopolize; to seize; to take into one's arms; to embrace; to fasten (with a rope etc)
缆车	lǎn chē	纟	cable car
懒得	lǎn dé	忄	not to feel like (doing sth); disinclined to
懒惰	lǎn duò	忄	idle; lazy
滥用	làn yòng	氵	to misuse; to abuse
狼	láng	犭	wolf
狼狈	láng bèi	犭	in a difficult situation; to cut a sorry figure; scoundrel! (derog.)
朗诵	lǎng sòng	月	to read aloud with expression; to recite; to declaim
浪	làng	氵	wave; breaker; unrestrained
捞	lāo	扌	to fish up; to dredge up
劳动力	láo dòng lì	力	labor force; manpower
劳累	láo lèi	力	tired; exhausted; worn out
劳务	láo wù	力	service (work done for money); services (as in "goods and services")
牢固	láo gù	牛	firm; secure
牢记	láo jì	牛	to keep in mind; to remember
牢牢	láo láo	牛	firmly; safely
唠叨	láo dao	口	to prattle; to chatter away; to nag
老伴儿	lǎo bàn r	老	erhua variant of 老伴; (coll.) (of an old couple) husband or wife
老大	lǎo dà	老	old age; very; eldest child in a family
老汉	lǎo hàn	老	old man; I (an old man referring to himself)
老化	lǎo huà	老	(of a person, population or material) to age; (of knowledge) to become outdated
老人家	lǎo rén jiā	老	polite term for old woman or man
老实说	lǎo shí shuō	老	honestly speaking; to be frank, ...
老远	lǎo yuǎn	老	very far away
老字号	lǎo zì hào	老	shop, firm, or brand of merchandise with a long-established reputation
姥姥	lǎo lao	女	(coll.) mother's mother; maternal grandmother
姥爷	lǎo ye	女	maternal grandfather (dialectal)
潦草	liáo cǎo	氵	slipshod; careless; slovenly; (of handwriting) scrawly; illegible
涝	lào	氵	flooded
乐器	yuè qì	丿	musical instrument
乐意	lè yì	丿	to be willing to do sth; to be ready to do sth; to be happy to do sth
乐园	lè yuán	丿	paradise
了结	liǎo jié	亅	to settle; to finish; to conclude
了却	liǎo què	亅	to resolve; to settle
勒	lè	力	to rein in; to compel; to force
雷同	léi tóng	雨	mirroring others; identical
类别	lèi bié	大	classification; category
累积	lěi jī	糸	to accumulate
累计	lěi jì	糸	to calculate the running total; cumulative; total
棱角	léng jiǎo	木	edge and corner; protrusion; sharpness (of a protrusion)
冷淡	lěng dàn	冫	cold; indifferent
冷冻	lěng dòng	冫	to freeze; to deep-freeze
冷酷	lěng kù	冫	unfeeling; callous
冷酷无情	lěng kù wú qíng	冫	cold-hearted; unfeeling; callous
冷落	lěng luò	冫	desolate; unfrequented; to treat sb coldly
冷门	lěng mén	冫	a neglected branch (of arts, science, sports etc); fig. a complete unknown who wins a competition
冷漠	lěng mò	冫	cold and detached towards sb; lack of regard; indifference
冷笑	lěng xiào	冫	to sneer; to laugh grimly; grin of dissatisfaction (bitterness, helplessness, indignation etc)
冷战	lěng zhàn	冫	cold war; (fig.) strained relationship; to be barely on speaking terms
愣	lèng	忄	to look distracted; to stare blankly; distracted
离谱儿	lí pǔr5	禸	Scientific
离奇	lí qí	禸	odd; bizarre
离职	lí zhí	禸	to leave one's job temporarily (e.g. for study); to leave one's job; to resign
黎明	lí míng	黍	dawn; daybreak
礼服	lǐ fú	礻	ceremonial robe; formal attire (dinner suit, evening gown etc)
礼品	lǐ pǐn	礻	gift; present
礼仪	lǐ yí	礻	etiquette; ceremony
里程碑	lǐ chéng bēi	里	milestone
理睬	lǐ cǎi	王	to heed; to pay attention to
理会	lǐ huì	王	to understand; to pay attention to; to take notice of
理科	lǐ kē	王	the sciences (as opposed to the humanities 科)
理念	lǐ niàn	王	idea; concept; philosophy
理事	lǐ shì	王	member of council; (literary) to take care of matters
理所当然	lǐ suǒ dāng rán	王	as it should be by rights (idiom); proper and to be expected as a matter of course; inevitable and right
理性	lǐ xìng	王	reason; rationality; rational
理直气壮	lǐ zhí qì zhuàng	王	in the right and self-confident (idiom); bold and confident with justice on one's side; to have the courage of one's convictions; just and forceful
力不从心	lì bù cóng xīn	力	less capable than desirable (idiom); not as strong as one would wish; the spirit is willing but the flesh is weak
力度	lì dù	力	strength; vigor; efforts
力求	lì qiú	力	to make every effort to; striving to do one's best
力所能及	lì suǒ néng jí	力	as far as one's capabilities extend (idiom); to the best of one's ability; within one's powers
力争	lì zhēng	力	to work hard for; to do all one can; to contend strongly
历程	lì chéng	厂	course; process
历届	lì jiè	厂	all previous (meetings, sessions etc)
历经	lì jīng	厂	to experience; to go through
历来	lì lái	厂	always; throughout (a period of time); (of) all-time
历时	lì shí	厂	to last; to take (time); period
立方	lì fāng	立	cube (math.); abbr. for 立方体; abbr. for 米
立方米	lì fāng mǐ	立	cubic meter (unit of volume)
立功	lì gōng	立	to render meritorious service (one the three imperishables 朽); to make worthy contributions; to distinguish oneself
立交桥	lì jiāo qiáo	立	overpass; flyover
立体	lì tǐ	立	three-dimensional; solid; stereoscopic
立足	lì zú	立	to stand; to have a footing; to be established
利害	lì hài	刂	pros and cons; advantages and disadvantages; gains and losses
利率	lì lǜ	刂	interest rates
利索	lì suo	刂	nimble
励志	lì zhì	力	to pursue a goal with determination; inspirational; motivational
粒	lì	米	grain; granule; classifier for small round things (peas, bullets, peanuts, pills, grains etc)
连滚带爬	lián gǔn dài pá	辶	rolling and crawling; trying frantically to escape (idiom)
连绵	lián mián	辶	continuous; unbroken; uninterrupted
连任	lián rèn	辶	to continue in (a political) office; to serve for another term of office
连锁	lián suǒ	辶	to interlock; to be linked; chain (store etc)
连锁店	lián suǒ diàn	辶	chain store
连夜	lián yè	辶	that very night; through the night; for several nights in a row
帘子	lián zi	巾	curtain
怜惜	lián xī	忄	to take pity on; to feel tenderness toward
莲子	lián zǐ	艹	lotus seed
联邦	lián bāng	耳	federal; federation; commonwealth
联欢	lián huān	耳	to have a get-together; celebration; party
联网	lián wǎng	耳	to connect (or be connected) to a network; to network
廉价	lián jià	广	cheaply-priced; low-cost
廉洁	lián jié	广	incorruptible; unbribable; honest
廉正	lián zhèng	广	upright and honest; integrity
廉政	lián zhèng	广	to govern with integrity; clean and honest government
脸颊	liǎn jiá	⺼	cheek
炼	liàn	火	to refine; to smelt
恋恋不舍	liàn liàn bù shě	心	reluctant to part
良	liáng	艮	good; very; very much
良心	liáng xīn	艮	conscience
良性	liáng xìng	艮	positive (in its effect); leading to good consequences; virtuous
凉爽	liáng shuǎng	冫	cool and refreshing
两口子	liǎng kǒu zi	一	husband and wife
两栖	liǎng qī	一	amphibious; dual-talented; able to work in two different lines
亮点	liàng diǎn	亠	highlight; bright spot
亮丽	liàng lì	亠	bright and beautiful
亮相	liàng xiàng	亠	to strike a pose (Chinese opera); (fig.) to make a public appearance; to come out in public (revealing one's true personality, opinions etc)
谅解	liàng jiě	讠	to understand; to make allowances for; understanding
辽阔	liáo kuò	辶	vast; extensive
疗法	liáo fǎ	疒	therapy; treatment
疗效	liáo xiào	疒	healing efficacy; healing effect
寥寥无几	liáo liáo wú jǐ	宀	just a very few (idiom); tiny number; not many at all; You count them on your fingers.
料到	liào dào	斗	to foresee; to anticipate
料理	liào lǐ	斗	to arrange; to handle; to cook
列举	liè jǔ	刂	a list; to list; to enumerate
劣势	liè shì	力	inferior; disadvantaged
劣质	liè zhì	力	shoddy; of poor quality
烈士	liè shì	灬	martyr
猎犬	liè quǎn	犭	hound; hunting dog
猎人	liè rén	犭	hunter
裂缝	liè fèng	衣	crack; crevice
裂痕	liè hén	衣	crack; gap; split
咧嘴	liě zuǐ	口	to grin
拎	līn	扌	to lift up; to carry in one's hand; Taiwan pr. [līng]
邻国	lín guó	阝	bordering country; neighbor country; neighboring countries
临	lín	丨	to face; to overlook; to arrive
临床	lín chuáng	丨	clinical
临街	lín jiē	丨	facing the street
临近	lín jìn	丨	close to; approaching
淋	lín	氵	to sprinkle; to drip; to pour
灵	líng	彐	quick; alert; efficacious
灵感	líng gǎn	彐	inspiration; insight; a burst of creativity in scientific or artistic endeavor
灵魂	líng hún	彐	soul; spirit
灵机一动	líng jī yī dòng	彐	a bright idea suddenly occurs (idiom); to hit upon an inspiration; to be struck by a brainwave
灵敏	líng mǐn	彐	smart; clever; sensitive
灵巧	líng qiǎo	彐	deft; nimble; ingenious
灵通	líng tōng	彐	fast and abundant (news); clever; effective
凌晨	líng chén	冫	very early in the morning; in the wee hours
零花钱	líng huā qián	雨	pocket money; allowance
零件	líng jiàn	雨	part; component
零钱	líng qián	雨	change (of money); small change; pocket money
零售	líng shòu	雨	to retail; to sell individually or in small quantities
领队	lǐng duì	页	to lead a group; leader of a group; captain (of sports squad)
领略	lǐng lu:è	页	to have a taste of; to realize; to appreciate
领会	lǐng huì	页	to understand; to comprehend; to grasp
领军	lǐng jūn	页	to lead troups; (fig.) to lead; leading
领事	lǐng shì	页	consul
领事馆	lǐng shì guǎn	页	consulate
领土	lǐng tǔ	页	territory
领悟	lǐng wù	页	to understand; to comprehend
领养	lǐng yǎng	页	to adopt (a child); adoption
领域	lǐng yù	页	domain; sphere; field
溜	liū	氵	to slip away; to escape in stealth; to skate
溜达	liū da	氵	to stroll; to go for a walk
浏览	liú lǎn	氵	to skim over; to browse
浏览器	liú lǎn qì	氵	browser (software)
流畅	liú chàng	氵	flowing (of speech, writing); fluent; smooth and easy
流程	liú chéng	氵	course; stream; sequence of processes
流浪	liú làng	氵	to drift about; to wander; to roam
流泪	liú lèi	氵	to shed tears
流量	liú liàng	氵	flow rate; throughput of passengers; volume of traffic; (hydrology) discharge; data traffic; network traffic; website traffic; mobile data
流露	liú lù	氵	to reveal (indirectly, implicitly); to show (interest, contempt etc) by means of one's actions, tone of voice etc
流氓	liú máng	氵	rogue; hoodlum; gangster
流入	liú rù	氵	to flow into; to drift into; influx
流失	liú shī	氵	(of soil etc) to wash away; to be eroded; (fig.) (of talented staff, followers of a religious faith, investment funds etc) to go elsewhere
流水	liú shuǐ	氵	running water; (business) turnover
流淌	liú tǎng	氵	to flow
流向	liú xiàng	氵	direction of a current; direction of flow; to flow toward
流血	liú xuè	氵	to bleed; to shed blood
流域	liú yù	氵	river basin; valley; drainage area
流转	liú zhuǎn	氵	to be on the move; to roam or wander; to circulate (of goods or capital)
留恋	liú liàn	田	reluctant to leave; to hate to have to go; to recall fondly
留念	liú niàn	田	to keep as a souvenir; to recall fondly
留神	liú shén	田	to take care; to be careful
留心	liú xīn	田	to be careful; to pay attention to
留意	liú yì	田	to be mindful; to pay attention to; to take note of
遛	liù	辶	to stroll; to walk (an animal)
柳树	liǔ shù	木	willow
龙舟	lóng zhōu	龙	dragon boat; imperial boat
笼统	lǒng tǒng	⺮	general; broad; sweeping
笼罩	lǒng zhào	⺮	to envelop; to shroud
笼子	lóng zi	⺮	cage; basket; container
聋	lóng	耳	deaf
聋人	lóng rén	耳	deaf person; hearing-impaired person
隆重	lóng zhòng	阝	grand; prosperous; ceremonious
垄断	lǒng duàn	龙	to monopolize
搂	lōu	扌	to draw towards oneself; to gather; to gather up (one's gown, sleeves etc)
芦花	lú huā	艹	reed catkin; reed flower
炉灶	lú zào	火	stove
炉子	lú zi	火	stove; oven; furnace
卤味	lǔ wèi	卤	food prepared by stewing in soy sauce and spices
鲁莽	lǔ mǎng	鱼	hot-headed; impulsive; reckless
录制	lù zhì	彐	to record (video or audio)
鹿	lù	鹿	deer
路程	lù chéng	足	route; path traveled; distance traveled
路灯	lù dēng	足	street lamp; street light
路段	lù duàn	足	stretch of road; section of a highway or railway
路况	lù kuàng	足	road condition(s) (e.g. surface, traffic flow etc)
路面	lù miàn	足	road surface
路人	lù rén	足	passer-by; stranger
路途	lù tú	足	(lit. and fig.) road; path
路子	lù zi	足	method; way; approach
露面	lòu miàn	雨	to show one's face; to appear (in public)
露天	lù tiān	雨	outdoors; al fresco; in the open
旅程	lǚ chéng	方	journey; trip
旅途	lǚ tú	方	journey; trip
铝	lǚ	钅	aluminum (chemistry)
屡	lǚ	尸	time and again; repeatedly; frequently
屡次	lǚ cì	尸	repeatedly; time and again
缕	lǚ	纟	strand; thread; detailed
履行	lǚ xíng	尸	to fulfill (one's obligations); to carry out (a task); to implement (an agreement)
率	lǜ	玄	rate; frequency
绿地	lǜ dì	纟	green area (e.g. urban park or garden)
绿灯	lǜ dēng	纟	green light (traffic signal); (fig.) permission to proceed
孪生	luán shēng	子	(adj.) twin
卵	luǎn	卩	egg; ovum; spawn
乱七八糟	luàn qī bā zāo	乚	(idiom) chaotic; in disorder; muddled
抡	lūn	扌	to swing (one's arms, a heavy object); to wave (a sword, one's fists); to fling (money)
伦理	lún lǐ	亻	ethics
轮换	lún huàn	车	to rotate; to take turns
轮廓	lún kuò	车	an outline; silhouette
轮流	lún liú	车	to alternate; to take turns
轮胎	lún tāi	车	tire; pneumatic tire
论述	lùn shù	讠	treatise; discourse; exposition
论坛	lùn tán	讠	forum (for discussion)
论证	lùn zhèng	讠	to prove a point; to expound on; to demonstrate or prove (through argument)
罗	luó	罒	gauze; to collect; to gather
萝卜	luó bo	艹	radish (Raphanus sativus), esp. white radish 白萝卜
螺丝	luó sī	虫	screw
裸	luǒ	衤	variant of 裸
裸露	luǒ lù	衤	naked; bare; uncovered; exposed
络绎不绝	luò yì bù jué	纟	(idiom) continuously; in an endless stream
落差	luò chā	艹	drop in elevation; (fig.) gap (in wages, expectations etc); disparity
落地	luò dì	艹	to fall to the ground; to be set on the ground; to reach to the ground
落户	luò hù	艹	to settle; to set up home
落下	luò xià	艹	to fall; to drop; to land (of projectile)
麻	má	麻	variant of 麻; hemp
麻痹	má bì	麻	paralysis; palsy; numbness
麻将	má jiàng	麻	mahjong
麻辣	má là	麻	hot and numbing
麻木	má mù	麻	numb; insensitive; apathetic
麻醉	má zuì	麻	anesthesia; to anesthetize; (fig.) to corrupt (sb's mind); to enervate; to numb the mind (to escape from harsh reality)
马后炮	mǎ hòu pào	马	lit. firing after the horse; fig. belated action; giving advice in hindsight
马虎	mǎ hu	马	careless; sloppy; negligent
马力	mǎ lì	马	horsepower
马桶	mǎ tǒng	马	chamber pot; wooden pan used as toilet; toilet bowl
马戏	mǎ xì	马	circus
码	mǎ	石	weight; number; code
埋藏	mái cáng	土	to bury; to hide by burying; hidden
埋伏	mái fú	土	to ambush; to lie in wait for; to lie low
埋没	mái mò	土	to engulf; to bury; to overlook
埋怨	mán yuàn	土	to complain; to grumble (about); to reproach
买不起	mǎi bu qǐ	大	cannot afford; can't afford buying
迈	mài	辶	to take a step; to stride
迈进	mài jìn	辶	to step in; to stride forward; to forge ahead
卖弄	mài nong	十	to show off; to make a display of
脉搏	mài bó	⺼	pulse (both medical and figurative)
脉络	mài luò	⺼	arteries and veins; network of blood vessels; vascular system (of a plant or animal)
蛮	mán	虫	barbarian; bullying; very
瞒	mán	目	to conceal from; to keep (sb) in the dark
满怀	mǎn huái	氵	to have one's heart filled with; (to collide) full on; (of farm animals) heavy with young
慢慢来	màn màn lái	忄	take your time; take it easy
慢性	màn xìng	忄	slow and patient; chronic (disease); slow to take effect (e.g. a slow poison)
漫	màn	氵	free; unrestrained; to inundate
漫游	màn yóu	氵	to travel around; to roam; (mobile telephony) roaming
蔓延	màn yán	艹	to extend; to spread
忙活	máng huo	忄	to be really busy; pressing business
忙碌	máng lù	忄	busy; bustling
忙乱	máng luàn	忄	rushed and muddled
盲目	máng mù	目	blind; blindly; ignorant
茫然	máng rán	艹	blankly; vacantly; at a loss
矛头	máo tóu	矛	spearhead; barb; an attack or criticism
茅台	Máo tái	艹	Maotai town in Renhuai county, Guizhou; Maotai liquor 茅台酒
茅台酒	máo tái jiǔ	艹	maotai (a Chinese liquor)
茂密	mào mì	艹	dense (of plant growth); lush
茂盛	mào shèng	艹	lush
冒充	mào chōng	冂	to feign; to pretend to be; to pass oneself off as
冒犯	mào fàn	冂	to offend
冒昧	mào mèi	冂	bold; presumptuous; to take the liberty of
冒险	mào xiǎn	冂	to take risks; to take chances; foray
没劲	méi jìn	氵	to have no strength; to feel weak; exhausted
没落	mò luò	氵	to decline; to wane
没说的	méi shuō de	氵	nothing to pick on; really good; nothing to discuss
没完没了	méi wán méi liǎo	氵	without end; incessantly; on and on
没意思	méi yì si	氵	boring; of no interest
没辙	méi zhé	氵	at one's wit's end; unable to find a way out
没准儿	méi zhǔn r	氵	erhua variant of 没准; not sure; maybe
枚	méi	木	classifier for coins, rings, badges, pearls, sporting medals, rockets, satellites etc; tree trunk; whip
玫瑰	méi guī	王	rugosa rose (shrub) (Rosa rugosa); rose flower
眉开眼笑	méi kāi yǎn xiào	目	brows raised in delight, eyes laughing (idiom); beaming with joy; all smiles
眉毛	méi mao	目	eyebrow
煤矿	méi kuàng	火	coal mine; coal seam
煤炭	méi tàn	火	coal
每当	měi dāng	母	whenever; every time
每逢	měi féng	母	every time; on each occasion; whenever
美德	měi dé	羊	virtue
美观	měi guān	羊	pleasing to the eye; beautiful; artistic
美化	měi huà	羊	to make more beautiful; to decorate; embellishment
美景	měi jǐng	羊	beautiful scenery
美满	měi mǎn	羊	happy; blissful
美妙	měi miào	羊	beautiful; wonderful; splendid
美人	měi rén	羊	beauty; belle
美味	měi wèi	羊	delicious; delicious food; delicacy
美中不足	měi zhōng bù zú	羊	everything is fine except for one small defect (idiom); the fly in the ointment
美滋滋	měi zī zī	羊	very happy; elated
魅力	mèi lì	鬼	charm; fascination; glamor
门当户对	mén dāng hù duì	门	the families are well-matched in terms of social status (idiom); (of a prospective marriage partner) an appropriate match
门槛	mén kǎn	门	doorstep; sill; threshold
门铃	mén líng	门	doorbell
门路	mén lù	门	way of doing sth; the right social connection
闷	mēn	门	stuffy; shut indoors; to smother
萌发	méng fā	艹	to sprout; to shoot; to bud
萌芽	méng yá	艹	to sprout (lit. or fig.); to bud; to germinate
盟友	méng yǒu	皿	ally
朦胧	méng lóng	月	(literary) (of moonlight) dim; (literary) murky; indistinct
猛烈	měng liè	犭	fierce; violent; vigorous; intense
猛然	měng rán	犭	suddenly; abruptly
梦幻	mèng huàn	木	dream; illusion; reverie
弥补	mí bǔ	弓	to complement; to make up for a deficiency
弥漫	mí màn	弓	to pervade; to fill the air; diffuse
迷惑	mí huo	辶	to puzzle; to confuse; to baffle
迷惑不解	mí huò bù jiě	辶	to feel puzzled
迷恋	mí liàn	辶	to be infatuated with; to be enchanted by; to be passionate about
迷路	mí lù	辶	to lose the way; lost; labyrinth
迷失	mí shī	辶	to lose (one's bearings); to get lost
谜	mèi	讠	see 谜儿, riddle
谜底	mí dǐ	讠	answer to a riddle
谜团	mí tuán	讠	riddle; enigma; unpredictable situation
谜语	mí yǔ	讠	riddle; conundrum
秘方	mì fāng	禾	secret recipe
秘诀	mì jué	禾	secret know-how; key (to longevity); secret (of happiness)
密不可分	mì bù kě fēn	宀	inextricably linked (idiom); inseparable
密度	mì dù	宀	density; thickness
密封	mì fēng	宀	to seal up
密集	mì jí	宀	concentrated; crowded together; intensive
蜜	mì	虫	honey
蜜蜂	mì fēng	虫	bee; honeybee
蜜月	mì yuè	虫	honeymoon
棉花	mián hua	木	cotton
免	miǎn	儿	to excuse sb; to exempt; to remove or dismiss from office
免不了	miǎn bù liǎo	儿	unavoidable; can't be avoided
免除	miǎn chú	儿	to prevent; to avoid; to excuse
免疫	miǎn yì	儿	immunity (to disease)
免职	miǎn zhí	儿	to relieve sb of his post; to sack; to demote
勉强	miǎn qiǎng	力	to do with difficulty; to force sb to do sth; reluctant
缅怀	miǎn huái	纟	to commemorate; to recall fondly; to think of the past
面部	miàn bù	面	face (body part)
面粉	miàn fěn	面	flour
面红耳赤	miàn hóng ěr chì	面	flushed with anger (or excitement)
面面俱到	miàn miàn jù dào	面	(idiom) take care of everything; handle everything
面目全非	miàn mù quán fēi	面	nothing remains the same (idiom); change beyond recognition
苗	miáo	艹	sprout
苗条	miáo tiao	艹	(of a woman) slim; slender; graceful
苗头	miáo tou	艹	first signs; development (of a situation)
描绘	miáo huì	扌	to describe; to portray
瞄准	miáo zhǔn	目	to take aim at; to target
渺小	miǎo xiǎo	氵	minute; tiny; negligible
庙	miào	广	temple; ancestral shrine; temple fair
庙会	miào huì	广	temple fair
灭绝	miè jué	火	to become extinct; to die out; to lose (sth abstract) completely; to exterminate
灭亡	miè wáng	火	to be destroyed; to become extinct; to perish
民办	mín bàn	民	run by the local people; privately operated
民俗	mín sú	民	popular custom
民用	mín yòng	民	(for) civilian use
民众	mín zhòng	民	the populace; the masses; the common people
敏捷	mǐn jié	攵	nimble; quick; shrewd
敏锐	mǐn ruì	攵	keen; sharp; acute
名副其实	míng fù qí shí	口	not just in name only, but also in reality (idiom); aptly named; worthy of the name
名贵	míng guì	口	famous and valuable; rare; precious
名利	míng lì	口	fame and profit
名气	míng qì	口	reputation; fame
名声	míng shēng	口	reputation
名言	míng yán	口	saying; famous remark
名著	míng zhù	口	masterpiece
明朗	míng lǎng	日	bright; clear; obvious
明媚	míng mèi	日	bright and beautiful
明智	míng zhì	日	sensible; wise; judicious
铭记	míng jì	钅	to engrave in one's memory
命名	mìng míng	口	to give a name to; to dub; to christen
命题	mìng tí	口	proposition (logic, math.); to assign an essay topic
摸索	mō suo	扌	to feel about; to grope about; to fumble
模拟	mó nǐ	木	imitation; to simulate; to imitate
磨合	mó hé	石	to break in; to wear in
磨难	mó nàn	石	a torment; a trial; tribulation
磨损	mó sǔn	石	to suffer wear and tear; to deteriorate through use; to wear out
蘑菇	mó gu	艹	mushroom; to pester; to dawdle
魔鬼	mó guǐ	鬼	devil
魔术	mó shù	鬼	magic
抹	mā	扌	to wipe
末日	mò rì	木	last day; end; final days
陌生	mò shēng	阝	strange; unfamiliar
莫非	mò fēi	艹	can it be possible that; could it be
莫过于	mò guò yú	艹	nothing can surpass
莫名其妙	mò míng qí miào	艹	(idiom) baffling; bizarre; without rhyme or reason; inexplicable
漠然	mò rán	氵	indifferent; apathetic; cold
墨	mò	土	ink stick; China ink; corporal punishment consisting of tattooing characters on the victim's forehead
默读	mò dú	黑	to read in silence
默默无闻	mò mò wú wén	黑	obscure and unknown (idiom); an outsider without any reputation; a nobody; an unknown quantity
默契	mò qì	黑	tacit understanding; mutual understanding; rapport
谋害	móu hài	讠	to conspire to murder; to plot against sb's life
谋求	móu qiú	讠	to seek; to strive for
谋生	móu shēng	讠	to seek one's livelihood; to work to support oneself; to earn a living
亩	mǔ	亠	old variant of 亩
牡丹	mǔ dan	牛	tree peony (Paeonia suffruticosa)
木板	mù bǎn	木	slab; board; plank
木材	mù cái	木	wood
木匠	mù jiàng	木	carpenter
木偶	mù ǒu	木	puppet
目不转睛	mù bù zhuǎn jīng	目	unable to take one's eyes off (idiom); to gaze steadily; to stare
目的地	mù dì dì	目	destination (location)
目瞪口呆	mù dèng kǒu dāi	目	dumbstruck (idiom); stupefied; stunned
目睹	mù dǔ	目	to witness; to see at first hand; to see with one's own eyes
目录	mù lù	目	catalog; table of contents; directory (on computer hard drive)
目中无人	mù zhōng wú rén	目	to consider everyone else beneath one (idiom); so arrogant that no-one else matters; condescending; to go about with one's nose in the air
沐浴露	mù yù lù	氵	shower gel
牧场	mù chǎng	牛	pasture; grazing land; ranch
牧民	mù mín	牛	herdsman
募捐	mù juān	力	to solicit contributions; to collect donations
墓碑	mù bēi	土	gravestone; tombstone
墓地	mù dì	土	cemetery; graveyard
幕	mù	巾	curtain or screen; canopy or tent; headquarters of a general
幕后	mù hòu	巾	behind the scenes
穆斯林	Mù sī lín	禾	Muslim
拿手	ná shǒu	手	expert in; good at
哪知道	nǎ zhī dào	口	who would have thought that ...?
纳闷儿	nà mèn r	纟	erhua variant of 纳闷; puzzled; bewildered
纳入	nà rù	纟	to bring into; to channel into; to integrate into
纳税	nà shuì	纟	to pay taxes
纳税人	nà shuì rén	纟	taxpayer
乃	nǎi	丿	to be; thus; so
乃至	nǎi zhì	丿	and even; to go so far as to
耐	nài	而	(bound form) to bear; to endure; to withstand
耐人寻味	nài rén xún wèi	而	thought-provoking; worth thinking over; to provide food for thought
耐性	nài xìng	而	patience
南瓜	nán guā	十	pumpkin
难处	nán chu	又	trouble; difficulty; problem
难得一见	nán dé yī jiàn	又	rarely seen
难点	nán diǎn	又	difficulty
难怪	nán guài	又	(it's) no wonder (that...); (it's) not surprising (that)
难关	nán guān	又	difficulty; crisis
难堪	nán kān	又	hard to take; embarrassed
难说	nán shuō	又	hard to tell (i.e. hard to judge or hard to predict); cannot bring oneself to say it
难为情	nán wéi qíng	又	embarrassed
难以想象	nányǐxiǎngxiàng	又	Unimaginable
难以置信	nán yǐ zhì xìn	又	hard to believe; incredible
挠	náo	扌	to scratch; to thwart; to yield
恼羞成怒	nǎo xiū chéng nù	忄	to fly into a rage out of humiliation; to be ashamed into anger (idiom)
脑海	nǎo hǎi	⺼	the mind; the brain
脑筋	nǎo jīn	⺼	brains; mind; head
闹事	nào shì	门	to cause trouble; to create a disturbance
闹着玩儿	nào zhe wán r	门	to play games; to joke around; to play a joke on sb
呐喊	nà hǎn	口	shout; rallying cry; cheering
内存	nèi cún	入	internal storage; computer memory; random access memory (RAM)
内阁	nèi gé	入	(government) cabinet
内涵	nèi hán	入	meaningful content; implication; connotation (semantics)
内幕	nèi mù	入	inside story; non-public information; behind the scenes
内向	nèi xiàng	入	reserved (personality); introverted; (economics etc) domestic-oriented
内行	nèi háng	入	expert; adept; experienced
内需	nèi xū	入	domestic demand
嫩	nèn	女	young and tender; (of food) tender; lightly cooked; (of color) light
能耗	néng hào	⺼	energy consumption
能耐	néng nài	⺼	ability; capability
能人	néng rén	⺼	capable person; Homo habilis, extinct species of upright East African hominid
能源	néng yuán	⺼	energy; power source
尼龙	ní lóng	尸	nylon (loanword)
泥潭	ní tán	氵	quagmire
泥土	ní tǔ	氵	earth; soil; mud; clay
拟	nǐ	扌	doubtful; suspicious; variant of 拟
拟定	nǐ dìng	扌	to draw up; to draft; to formulate
逆	nì	辶	contrary; opposite; backwards
匿名	nì míng	匸	anonymous
年画	nián huà	干	New Year (Spring Festival) picture
年迈	nián mài	干	old; aged
年限	nián xiàn	干	age limit; fixed number of years
年薪	nián xīn	干	annual salary
年夜饭	nián yè fàn	干	New Year's Eve family dinner
年终	nián zhōng	干	end of the year
黏	nián	黍	sticky; glutinous; (Tw) to adhere
念念不忘	niàn niàn bù wàng	心	to keep in mind constantly (idiom)
念书	niàn shū	心	to read; to study
念头	niàn tou	心	thought; idea; intention
酿造	niàng zào	酉	to brew; to make (wine, vinegar, soybean paste etc) by fermentation
娘	niáng	女	mother; young lady; (coll.) effeminate
鸟巢	niǎo cháo	鸟	bird's nest; nickname for Beijing 2008 Olympic stadium
尿	niào	尸	to urinate; urine
捏	niē	扌	to hold between the thumb and fingers; to pinch; to mold (using the fingers)
宁可	nìng kě	宀	preferably; one would prefer to...(or not to...); would rather
宁愿	nìng yuàn	宀	would rather ... (than ...)
拧	níng	扌	to pinch; wring
凝固	níng gù	冫	to freeze; to solidify; to congeal
凝聚	níng jù	冫	to condense; to coagulate; coacervation (i.e. form tiny droplets)
扭曲	niǔ qū	扌	to twist; to warp; to distort
扭头	niǔ tóu	扌	to turn one's head; to turn around
扭转	niǔ zhuǎn	扌	to reverse; to turn around (an undesirable situation); (mechanics) torsion
纽带	niǔ dài	纟	tie; link; bond
纽扣	niǔ kòu	纟	button
农场	nóng chǎng	冖	farm
农历	nóng lì	冖	the traditional Chinese calendar; the lunar calendar
农民工	nóng mín gōng	冖	migrant worker (who moved from a rural area of China to a city to find work)
农作物	nóng zuò wù	冖	(farm) crops
浓厚	nóng hòu	氵	dense; thick (fog, clouds etc); to have a strong interest in
浓缩	nóng suō	氵	to concentrate (a liquid); concentration; espresso coffee
浓郁	nóng yù	氵	rich; strong; heavy (fragrance)
浓重	nóng zhòng	氵	dense; thick; strong
弄虚作假	nòng xū zuò jiǎ	廾	to practice fraud (idiom); by trickery
奴隶	nú lì	女	slave
女婿	nǚ xu	女	daughter's husband; son-in-law
暖烘烘	nuǎn hōng hōng	日	nice and warm; cozy; heartwarming
虐待	nu:è dài	虍	to mistreat; to maltreat; to abuse
挪	nuó	扌	to shift; to move
诺言	nuò yán	讠	promise
哦	é	口	to chant
殴打	ōu dǎ	殳	to beat up; to come to blows; battery (law)
呕吐	ǒu tù	口	to vomit
趴	pā	足	to lie on one's stomach; to lean forward, resting one's upper body (on a desktop etc); (Tw) percent
拍板	pāi bǎn	扌	clapper-board; auctioneer's hammer; to beat time with clappers
拍卖	pāi mài	扌	to auction; auction sale; to sell at a reduced price
拍戏	pāi xì	扌	to shoot a movie
徘徊	pái huái	彳	to pace back and forth; to dither; to hesitate; (of sales figures etc) to fluctuate
排斥	pái chì	扌	to reject; to exclude; to eliminate
排放	pái fàng	扌	to arrange in order; to emit; to discharge (exhaust gas, waste water etc); (of animals) to ovulate; to discharge semen
排练	pái liàn	扌	to rehearse; rehearsal
牌照	pái zhào	片	(business) license; vehicle license; car registration
派别	pài bié	氵	group; sect; clique; faction; school
派遣	pài qiǎn	氵	to send (on a mission); to dispatch
攀	pān	手	to climb (by pulling oneself up); to implicate; to claim connections of higher status
攀升	pān shēng	手	to clamber up; (of prices etc) to rise
盘算	pán suàn	皿	to plot; to scheme; to calculate
判处	pàn chǔ	刂	to sentence; to condemn
判定	pàn dìng	刂	to judge; to decide; judgment
判决	pàn jué	刂	judgment (by a court of law); to pass judgment on; to sentence
叛逆	pàn nì	又	to rebel; to revolt; a rebel
盼	pàn	目	to hope for; to long for; to expect
庞大	páng dà	广	huge; enormous; tremendous
旁观	páng guān	方	spectator; non-participant
抛	pāo	扌	to throw; to toss; to fling
抛开	pāo kāi	扌	to throw out; to get rid of
抛弃	pāo qì	扌	to abandon; to discard; to renounce
刨	bào	刂	carpenter's plane; to plane (woodwork); to shave off
跑车	pǎo chē	足	racing bicycle; racing car; sports car; (of a conductor or attendant) to work on a train; (mining) (of a cable-car) to slip away (in an accident)
跑道	pǎo dào	足	athletic track; track; runway (i.e. airstrip)
跑龙套	pǎo lóng tào	足	to play a small role
泡沫	pào mò	氵	foam; (soap) bubble; (economic) bubble
胚胎	pēi tāi	⺼	embryo
陪伴	péi bàn	阝	to accompany
陪葬	péi zàng	阝	to be buried with or next to dead person (of deceased's partner, or of funerary objects)
赔钱	péi qián	贝	to lose money; to pay for damages
佩服	pèi fú	亻	to admire
配件	pèi jiàn	酉	component; part; fitting
配偶	pèi ǒu	酉	spouse
配送	pèi sòng	酉	to put together an order and deliver it (i.e. 配货 and 送货); to deliver (goods)
配音	pèi yīn	酉	dubbing (filmmaking)
喷泉	pēn quán	口	fountain
抨击	pēng jī	扌	to attack (verbally or in writing)
烹调	pēng tiáo	灬	to cook
蓬勃	péng bó	艹	vigorous; flourishing; full of vitality
鹏程万里	péng chéng wàn lǐ	鸟	the fabled roc flies ten thousand miles (idiom); one's future prospects are brilliant
膨胀	péng zhàng	⺼	to expand; to inflate; to swell
捧	pěng	扌	to clasp; to cup the hands; to hold up with both hands
捧场	pěng chǎng	扌	to cheer on (originally esp. as paid stooge); to root for sb; to sing sb's praises
碰钉子	pèng dīng zi	石	to meet with a rebuff
碰巧	pèng qiǎo	石	by chance; by coincidence; to happen to
碰上	pèng shàng	石	to run into; to come upon; to meet
碰撞	pèng zhuàng	石	to collide; collision
批发	pī fā	扌	wholesale; bulk trade; distribution
批判	pī pàn	扌	to criticize; critique
披露	pī lù	扌	to reveal; to publish; to make public
劈	pī	刀	to hack; to chop; to split open
皮带	pí dài	皮	strap; leather belt
疲惫	pí bèi	疒	beaten; exhausted; tired
疲惫不堪	pí bèi bù kān	疒	exhausted; fatigued to the extreme
疲倦	pí juàn	疒	to tire; tired
疲劳	pí láo	疒	fatigue; wearily; weariness
脾	pí	⺼	spleen
匹配	pǐ pèi	匸	to mate or marry; to match; matching
媲美	pì měi	女	to match; is comparable with
僻静	pì jìng	亻	lonely; secluded
譬如	pì rú	言	for example; for instance; such as
譬如说	pì rú shuō	言	for example
偏差	piān chā	亻	bias; deviation
偏方	piān fāng	亻	folk remedy; home remedy
偏见	piān jiàn	亻	prejudice; bias
偏僻	piān pì	亻	remote; desolate; far from the city
偏偏	piān piān	亻	(indicates that sth turns out just the opposite of what one would wish) unfortunately; as it happened; (indicates that sth is the opposite of what would be normal or reasonable) stubbornly
偏向	piān xiàng	亻	partial towards sth; to prefer; to incline
偏远	piān yuǎn	亻	remote; far from civilization
篇幅	piān fu	⺮	length (of a piece of writing); space occupied on a printed page
片段	piàn duàn	片	fragment (of speech etc); extract (from book etc); episode (of story etc)
片子	piān zi	片	film; movie; film reel
骗人	piàn rén	马	to cheat sb; a scam
飘	piāo	风	variant of 飘
票房	piào fáng	示	box office
漂	piāo	氵	to float; to drift
撇	piē	扌	to cast away; to fling aside
拼搏	pīn bó	扌	to struggle; to wrestle
拼命	pīn mìng	扌	to do one's utmost; with all one's might; at all costs; (to work or fight) as if one's life depends on it
贫富	pín fù	贝	poor and rich
贫穷	pín qióng	贝	poor; impoverished
频率	pín lǜ	页	frequency
频频	pín pín	页	repeatedly; again and again; continuously
品尝	pǐn cháng	口	to taste a small amount; to sample
品德	pǐn dé	口	moral character
品位	pǐn wèi	口	rank; grade; quality
品行	pǐn xíng	口	behavior; moral conduct
聘	pìn	耳	to engage (a teacher etc); to hire; to betroth
聘任	pìn rèn	耳	to appoint (to a position); appointed
聘用	pìn yòng	耳	to employ; to hire
乒乓球	pīng pāng qiú	丿	table tennis; ping-pong; table tennis ball
平常心	píng cháng xīn	广	levelheadedness; calmness; equanimity
平淡	píng dàn	广	flat; dull; ordinary
平和	píng hé	广	gentle; mild; moderate
平价	píng jià	广	reasonably priced; inexpensive; to keep prices down
平面	píng miàn	广	plane (flat surface); print media
平民	píng mín	广	ordinary people; commoner; civilian
平日	píng rì	广	ordinary day; everyday; ordinarily
平息	píng xī	广	to settle (a dispute); to quieten down; to suppress
评定	píng dìng	讠	to evaluate; to make one's judgment
评论员	píng lùn yuán	讠	commentator
评判	píng pàn	讠	to judge (a competition); to appraise
评审	píng shěn	讠	to appraise; to evaluate; to judge
评委	píng wěi	讠	evaluation committee; judging panel; judging panel member; adjudicator (abbr. for 评选委员会委员)
凭借	píng jiè	几	to rely on; to depend on; by means of
凭着	píng zhe	几	relying on; on the basis of
凭证	píng zhèng	几	proof; certificate; receipt
瓶颈	píng jǐng	瓦	neck of a bottle; (fig.) bottleneck; problem that impedes progress
萍水相逢	píng shuǐ xiāng féng	艹	strangers coming together by chance (idiom)
颇	pō	页	rather; quite; considerably
迫不及待	pò bù jí dài	辶	impatient (idiom); in a hurry; itching to get on with it
迫害	pò hài	辶	to persecute
迫使	pò shǐ	辶	to force; to compel
破案	pò àn	石	to solve a case; shabby old table
破除	pò chú	石	to eliminate; to do away with; to get rid of
破解	pò jiě	石	to break (a bond, constraint etc); to explain; to unravel
破旧	pò jiù	石	shabby
破裂	pò liè	石	to burst; to rupture; (of a relationship etc) to break down
破灭	pò miè	石	to be shattered; to be annihilated (of hope, illusions etc)
破碎	pò suì	石	to smash to pieces; to shatter
魄力	pò lì	鬼	courage; daring; boldness
泼冷水	pō lěng shuǐ	氵	to pour cold water on; (fig.) to dampen sb's enthusiasm
扑克	pū kè	扌	poker (game) (loanword); playing cards
扑面而来	pū miàn ér lái	扌	lit. sth hits one in the face; directly in one's face; sth assaults the senses
菩萨	Pú sà	艹	Bodhisattva (Buddhism)
朴实	pǔ shí	木	plain; simple; guileless
朴素	pǔ sù	木	plain and simple; unadorned; simple living
普通人	pǔ tōng rén	日	ordinary person; private citizen; people
谱	pǔ	讠	chart; list; table
铺路	pū lù	钅	to pave (with paving stones); to lay a road; (fig.) to lay the groundwork (for sth)
瀑布	pù bù	氵	waterfall
曝光	bào guāng	日	to expose (photography); (fig.) to expose (a scandal); (advertising) exposure
七嘴八舌	qī zuǐ bā shé	一	lively discussion with everybody talking at once
沏	qī	氵	to steep (tea)
凄凉	qī liáng	冫	mournful; miserable
期盼	qī pàn	月	to expect; to await
欺骗	qī piàn	欠	to deceive; to cheat
欺诈	qī zhà	欠	to cheat
漆	qī	氵	paint; lacquer; to paint (furniture, walls etc)
齐心协力	qí xīn xié lì	齐	to work with a common purpose (idiom); to make concerted efforts; to pull together; to work as one
其后	qí hòu	八	next; later; after that
其间	qí jiān	八	in between; within that interval; in the meantime
奇花异草	qí huā yì cǎo	大	very rarely seen, unusual (idiom)
奇迹	qí jì	大	miracle; miraculous; wonder
奇特	qí tè	大	peculiar; unusual; queer
歧视	qí shì	止	to discriminate against; discrimination
祈祷	qí dǎo	礻	to pray; to say one's prayers; prayer
棋	qí	木	variant of 棋
棋子	qí zǐ	木	chess piece; (fig.) a pawn (used by others for their own purposes)
旗袍	qí páo	方	Chinese-style dress; cheongsam
旗帜	qí zhì	方	ensign; flag
乞丐	qǐ gài	乙	beggar
乞求	qǐ qiú	乙	to beg
乞讨	qǐ tǎo	乙	to beg; to go begging
岂有此理	qǐ yǒu cǐ lǐ	山	how can this be so? (idiom); preposterous; ridiculous; absurd
启迪	qǐ dí	口	to edify; enlightenment
启蒙	qǐ méng	口	variant of 启蒙; to instruct the young
启示	qǐ shì	口	to reveal; to enlighten; enlightenment
起步	qǐ bù	走	to set out; to set in motion; the start (of some activity)
起草	qǐ cǎo	走	to make a draft; to draw up (plans)
起程	qǐ chéng	走	to set out; to leave
起初	qǐ chū	走	originally; at first; at the outset
起伏	qǐ fú	走	to move up and down; to undulate; ups and downs
起劲	qǐ jìn	走	energetic; vigorous; enthusiastic
起跑线	qǐ pǎo xiàn	走	the starting line (of a race); scratch line (in a relay race)
起源	qǐ yuán	走	origin; to originate; to come from
气愤	qì fèn	气	indignant; furious
气管	qì guǎn	气	windpipe; trachea; respiratory tract
气馁	qì něi	气	to be discouraged
气派	qì pài	气	impressive; stylish; magnificent
气泡	qì pào	气	bubble; blister (in metal); (of beverages) sparkling
气魄	qì pò	气	spirit; boldness; positive outlook
气势	qì shì	气	imposing manner; loftiness; grandeur
气味	qì wèi	气	odor; scent
气息	qì xī	气	breath; smell; odor
气质	qì zhì	气	temperament; personality traits; manners
迄今	qì jīn	辶	so far; to date; until now
迄今为止	qì jīn wéi zhǐ	辶	so far; up to now; still (not)
契机	qì jī	大	opportunity; turning point; juncture
契约	qì yuē	大	agreement; contract
器材	qì cái	口	equipment; material
器械	qì xiè	口	apparatus; instrument; equipment
掐	qiā	扌	to pick (flowers); to pinch; to nip
恰到好处	qià dào hǎo chù	忄	it's just perfect; it's just right
恰恰相反	qià qià xiāng fǎn	忄	just the opposite
恰巧	qià qiǎo	忄	by chance; as chance would have it
恰如其分	qià rú qí fèn	忄	(idiom) appropriate; apt; just right
洽谈	qià tán	氵	to discuss
千变万化	qiān biàn wàn huà	十	countless changes; constant permutation
千方百计	qiān fāng bǎi jì	十	lit. thousand ways, a hundred plans (idiom); by every possible means
千家万户	qiān jiā wàn hù	十	every family (idiom)
千军万马	qiān jūn wàn mǎ	十	magnificent army with thousands of men and horses (idiom); impressive display of manpower; all the King's horses and all the King's men
千钧一发	qiān jūn yī fà	十	a thousand pounds hangs by a thread (idiom); imminent peril; a matter of life or death
迁	qiān	辶	to move; to shift; to change (a position or location etc)
迁就	qiān jiù	辶	to yield; to adapt to; to accommodate to (sth)
迁移	qiān yí	辶	to migrate; to move
牵扯	qiān chě	大	to involve; to implicate; to be interrelated
牵挂	qiān guà	大	to worry about; to be concerned about
牵涉	qiān shè	大	to involve; implicated
牵头	qiān tóu	大	to lead (an animal by the head); to take the lead; to coordinate (a combined operation)
牵制	qiān zhì	大	to control; to curb; to restrict
铅	qiān	钅	old variant of 铅
谦逊	qiān xùn	讠	humble; modest; unpretentious
签署	qiān shǔ	⺮	to sign (an agreement)
前辈	qián bèi	刂	senior; older generation; precursor
前不久	qián bù jiǔ	刂	not long ago; not long before
前赴后继	qián fù hòu jì	刂	to advance dauntlessly in wave upon wave (idiom)
前期	qián qī	刂	preceding period; early stage
前任	qián rèn	刂	predecessor; ex-; former
前所未有	qián suǒ wèi yǒu	刂	unprecedented
前台	qián tái	刂	stage; proscenium; foreground in politics etc (sometimes derog.)
前无古人	qián wú gǔ rén	刂	(idiom) unprecedented; unheard of
前夕	qián xī	刂	eve; the day before
前线	qián xiàn	刂	front line; military front; workface
前沿	qián yán	刂	front-line; forward position; outpost
前仰后合	qián yǎng hòu hé	刂	to sway to and fro; to rock back and forth
前者	qián zhě	刂	the former
虔诚	qián chéng	虍	pious; devout; sincere
钱财	qián cái	钅	wealth; money
钳子	qián zi	钅	pliers; pincers; tongs
潜能	qián néng	氵	potential; hidden capability
潜水	qián shuǐ	氵	to dive; to go under water; (in an online forum) to lurk
潜艇	qián tǐng	氵	submarine
潜移默化	qián yí mò huà	氵	imperceptible influence; to influence secretly
潜在	qián zài	氵	hidden; potential; latent
谴责	qiǎn zé	讠	to denounce; to condemn; to criticize
欠缺	qiàn quē	欠	to be deficient in; lapse; deficiency
欠条	qiàn tiáo	欠	IOU; certificate of indebtedness
歉意	qiàn yì	欠	apology; regret
呛	qiāng	口	to choke (because of swallowing the wrong way)
枪毙	qiāng bì	木	to execute by firing squad; to shoot dead; fig. to discard
腔	qiāng	⺼	(bound form) cavity; tune; accent (in one's speech)
强加	qiáng jiā	弓	to impose; to force upon
强劲	qiáng jìng	弓	strong; powerful; robust
强项	qiáng xiàng	弓	key strength; strong suit; specialty
强行	qiáng xíng	弓	to do sth by force; Taiwan pr. [qiǎng xíng]
强硬	qiáng yìng	弓	tough; unyielding; hard-line
强占	qiáng zhàn	弓	to occupy by force
强制	qiáng zhì	弓	to force; to compel; to coerce; forced; compulsory; Taiwan pr. [qiǎng zhì]
抢夺	qiǎng duó	扌	to plunder; to pillage; to forcibly take
抢劫	qiǎng jié	扌	to rob; looting
抢眼	qiǎng yǎn	扌	eye-catching
敲边鼓	qiāo biān gǔ	攴	to back sb up; to support sb in an argument; (lit. to beat nearby drum)
敲诈	qiāo zhà	攴	to rip off; to extort (money); extortion
乔装	qiáo zhuāng	大	to pretend; to feign; to disguise oneself
瞧不起	qiáo bù qǐ	目	to look down upon; to hold in contempt
巧合	qiǎo hé	工	coincidence; coincidental; to coincide
窍门	qiào mén	穴	a trick; an ingenious method; know-how
翘	qiáo	羽	outstanding; to raise
撬	qiào	扌	to lift; to pry open; to lever open
且	qiě	一	and; moreover; yet
切除	qiē chú	刀	to excise; to cut out (a tumor)
切断	qiē duàn	刀	to cut off; to sever
切割	qiē gē	刀	to cut
切身	qiè shēn	刀	direct; concerning oneself; personal
窃取	qiè qǔ	穴	to steal (usu. private information, intellectual property etc)
亲和力	qīn hé lì	立	(personal) warmth; approachability; accessibility
亲近	qīn jìn	立	intimate; to get close to
亲朋好友	qīn péng hǎo yǒu	立	friends and family; kith and kin
亲戚	qīn qi	立	a relative (i.e. family relation)
亲情	qīn qíng	立	affection; family love; love, esp. within a married couple or between parents and children
亲热	qīn rè	立	affectionate; intimate; warmhearted; to show affection for; (coll.) to get intimate with sb
亲身	qīn shēn	立	personal; oneself
亲生	qīn shēng	立	one's own (child) (i.e. one's child by birth); biological (parents); birth (parents)
亲手	qīn shǒu	立	personally; with one's own hands
亲友	qīn yǒu	立	friends and relatives
侵略	qīn lu:è	亻	to invade; invasion
侵害	qīn hài	亻	to encroach on; to infringe on
侵权	qīn quán	亻	to infringe the rights of; to violate; infringement
侵占	qīn zhàn	亻	to invade and occupy (territory)
钦佩	qīn pèi	钅	to admire; to look up to; to respect sb greatly
勤工俭学	qín gōng jiǎn xué	力	to work part time while studying; work-study program
勤快	qín kuài	力	diligent; hardworking
勤劳	qín láo	力	hardworking; industrious; diligent
寝室	qǐn shì	宀	bedroom; dormitory
青春期	qīng chūn qī	青	puberty; adolescence
青蛙	qīng wā	青	frog; (old) (slang) ugly guy
轻而易举	qīng ér yì jǔ	车	easy; with no difficulty
轻蔑	qīng miè	车	scornful; disdainful; contemptuous; pejorative; disdain; contempt
轻微	qīng wēi	车	slight; light; trivial
轻型	qīng xíng	车	light (machinery, aircraft etc)
倾家荡产	qīng jiā dàng chǎn	亻	to lose a family fortune (idiom)
倾诉	qīng sù	亻	to say everything (that is on one's mind)
倾听	qīng tīng	亻	to listen attentively
倾销	qīng xiāo	亻	to dump (goods, products)
倾斜	qīng xié	亻	to incline; to lean; to slant
清除	qīng chú	氵	to clear away; to eliminate; to get rid of
清脆	qīng cuì	氵	sharp and clear; crisp; melodious
清单	qīng dān	氵	list of items
清淡	qīng dàn	氵	light (of food, not greasy or strongly flavored); insipid; slack (sales)
清静	qīng jìng	氵	quiet; peaceful and quiet
清凉	qīng liáng	氵	cool; refreshing; (of clothing) skimpy
清明	qīng míng	氵	clear and bright; sober and calm; (of a government or administration) well ordered
清晰	qīng xī	氵	clear; distinct
清新	qīng xīn	氵	fresh and clean
清真寺	qīng zhēn sì	氵	mosque
情	qíng	忄	feeling; emotion; passion
情报	qíng bào	忄	information; intelligence
情不自禁	qíng bù zì jīn	忄	unable to restrain emotions; cannot help
情调	qíng diào	忄	sentiment; tone and mood; taste
情怀	qíng huái	忄	feelings; mood
情结	qíng jié	忄	complex (psychology)
情侣	qíng lǚ	忄	sweethearts; lovers
情人	qíng rén	忄	lover; sweetheart
情谊	qíng yì	忄	friendship; camaraderie
情愿	qíng yuàn	忄	willingness; would rather (agree to X than Y)
请柬	qǐng jiǎn	讠	invitation card; written invitation
请帖	qǐng tiě	讠	invitation card; written invitation
庆典	qìng diǎn	广	celebration
庆贺	qìng hè	广	to congratulate; to celebrate
庆幸	qìng xìng	广	to rejoice; to be glad
丘陵	qiū líng	一	hills
囚犯	qiú fàn	囗	prisoner; convict
求婚	qiú hūn	氺	to propose marriage
求救	qiú jiù	氺	to seek help (when in distress or having difficulties)
求学	qiú xué	氺	to seek knowledge; to study; to attend college
求医	qiú yī	氺	to seek medical treatment; to see a doctor
求证	qiú zhèng	氺	to seek proof; to seek confirmation
求助	qiú zhù	氺	to request help; to appeal (for help)
曲	qū	曰	bent; crooked; wrong
曲线	qū xiàn	曰	curve; curved line; indirect
曲折	qū zhé	曰	winding; (fig.) complicated
驱动	qū dòng	马	to drive; to propel; drive (vehicle wheel)
驱逐	qū zhú	马	to expel; to deport; banishment
屈服	qū fú	尸	to surrender; to succumb; to yield
趋于	qū yú	走	to tend towards
取代	qǔ dài	又	to replace; to supersede; to supplant
取缔	qǔ dì	又	to suppress; to crack down on; to prohibit
取而代之	qǔ ér dài zhī	又	(idiom) to replace; to supersede; to take its (or her etc) place
取经	qǔ jīng	又	to journey to India on a quest for the Buddhist scriptures; to learn by studying another's experience
取决于	qǔ jué yú	又	to hinge on; to be decided by; to depend on
取暖	qǔ nuǎn	又	to warm oneself (by a fire etc)
取胜	qǔ shèng	又	to score a victory; to prevail over one's opponents
取笑	qǔ xiào	又	to tease; to make fun of
娶	qǔ	女	to take a wife; to marry (a woman)
去除	qù chú	厶	to remove; to dislodge
去处	qù chù	厶	place; destination
去向	qù xiàng	厶	direction in which sb or sth has gone; whereabouts
趣味	qù wèi	走	fun; interest; delight; taste; liking; preference
圈套	quān tào	囗	trap; snare; trick
圈子	quān zi	囗	circle; ring; (social) circle
全程	quán chéng	入	the whole distance; from beginning to end
全方位	quán fāng wèi	入	all around; omnidirectional; complete
全局	quán jú	入	overall situation
全力以赴	quán lì yǐ fù	入	to do at all costs; to make an all-out effort
全能	quán néng	入	omnipotent; all-round; strong in every area
全文	quán wén	入	entire text; full text
全心全意	quán xīn quán yì	入	heart and soul; wholeheartedly
全长	quán cháng	入	overall length; span
权衡	quán héng	木	to consider; to weigh (a matter); to balance (pros and cons)
权威	quán wēi	木	authority; authoritative; power and prestige
权益	quán yì	木	rights; interests; rights and benefits
拳	quán	手	fist; boxing
拳头	quán tou	手	fist; clenched fist; competitive (product)
劝告	quàn gào	力	to advise; to urge; to exhort
劝说	quàn shuō	力	to persuade; persuasion; to advise
劝阻	quàn zǔ	力	to advise against; to dissuade
缺口	quē kǒu	缶	nick; jag; gap
缺失	quē shī	缶	lack; deficiency; shortcoming; flaw; defect; to be deficient; to lack
缺席	quē xí	缶	to be absent
确切	què qiè	石	definite; exact; precise
确信	què xìn	石	to be convinced; to be sure; to firmly believe
确凿	què záo	石	definite; conclusive; undeniable
确诊	què zhěn	石	to make a definite diagnosis; confirmed (case of a specific disease)
燃放	rán fàng	火	to light; to set off (firecrackers etc)
燃气	rán qì	火	fuel gas (coal gas, natural gas, methane etc)
燃油	rán yóu	火	fuel oil
嚷	rǎng	口	to shout; to bellow; to make a big deal of sth
让步	ràng bù	讠	to concede; to give in; to yield
饶	ráo	饣	rich; abundant; exuberant
饶恕	ráo shù	饣	to forgive; to pardon; to spare
扰乱	rǎo luàn	扌	to disturb; to perturb; to harass
绕行	rào xíng	纟	to take a circular (or circuitous) route; to do a circuit; (of a planet) to orbit
惹	rě	心	to provoke; to irritate; to vex
热潮	rè cháo	灬	upsurge; popular craze
热带	rè dài	灬	the tropics; tropical
热气	rè qì	灬	steam; heat
热气球	rè qì qiú	灬	hot air balloon
热腾腾	rè téng téng	灬	steaming hot; (fig.) bustling; hectic
热衷	rè zhōng	灬	to feel strongly about; to be fond of; obsession
人次	rén cì	人	person-times; visits; classifier for number of people participating
人道	rén dào	人	human sympathy; humanitarianism; humane
人格	rén gé	人	personality; integrity; dignity
人工智能	rén gōng zhì néng	人	artificial intelligence (AI)
人均	rén jūn	人	per capita
人品	rén pǐn	人	moral standing; moral quality; character
人气	rén qì	人	popularity; personality; character
人情	rén qíng	人	human emotions; social relationship; friendship
人身	rén shēn	人	person; personal; human body
人事	rén shì	人	personnel; human resources; human affairs
人手	rén shǒu	人	manpower; staff; human hand
人体	rén tǐ	人	human body
人为	rén wéi	人	artificial; man-made; having human cause or origin
人文	rén wén	人	humanities; human affairs; culture
人行道	rén xíng dào	人	sidewalk
人性	rén xìng	人	human nature; humanity; human
人选	rén xuǎn	人	choice of person; candidate
人缘儿	rén yuán r	人	erhua variant of 人缘; relations with other people
人造	rén zào	人	man-made; artificial; synthetic
人质	rén zhì	人	hostage
仁慈	rén cí	亻	benevolent; charitable; kind
忍饥挨饿	rěn jī ái è	心	starving; famished
忍耐	rěn nài	心	to endure; to bear with; to exercise patience
忍心	rěn xīn	心	to have the heart to do sth; to steel oneself to a task
认错	rèn cuò	讠	to admit an error; to acknowledge one's mistake
认证	rèn zhèng	讠	to authenticate; to approve
认知	rèn zhī	讠	cognition; cognitive; understanding
任命	rèn mìng	亻	to appoint; (job) appointment
任期	rèn qī	亻	term of office; tenure (entire period in office)
任人宰割	rèn rén zǎi gē	亻	to get trampled on (idiom); to be taken advantage of
任意	rèn yì	亻	any; arbitrary; at will
任职	rèn zhí	亻	to hold a post; to take office
韧性	rèn xìng	韦	toughness
日程	rì chéng	日	schedule; itinerary
日复一日	rì fù yī rì	日	day after day
日后	rì hòu	日	sometime; someday (in the future)
日前	rì qián	日	the other day; a few days ago
日趋	rì qū	日	(increasing) day by day; (more critical) with every passing day; gradually
日新月异	rì xīn yuè yì	日	daily renewal, monthly change (idiom); every day sees new developments; rapid progress
日益	rì yì	日	day by day; more and more; increasingly
荣获	róng huò	艹	be honored with
荣幸	róng xìng	艹	honored (to have the privilege of ...)
荣誉	róng yù	艹	honor; credit; glory
容光焕发	róng guāng huàn fā	宀	face glowing (idiom); looking radiant; all smiles
容量	róng liàng	宀	capacity; volume; quantitative (science)
容纳	róng nà	宀	to hold; to contain; to accommodate
容忍	róng rěn	宀	to put up with; to tolerate
容许	róng xǔ	宀	to permit; to allow
容颜	róng yán	宀	mien; complexion
溶解	róng jiě	氵	to dissolve
融	róng	鬲	to melt; to thaw; to blend
融化	róng huà	鬲	to melt; to thaw; to dissolve
融洽	róng qià	鬲	harmonious; friendly relations; on good terms with one another
冗长	rǒng cháng	冖	long and tedious; redundant; superfluous
柔和	róu hé	木	gentle; soft
柔软	róu ruǎn	木	soft
揉	róu	扌	to knead; to massage; to rub
如果说	rú guǒ shuō	女	if; if one were to say
如实	rú shí	女	as things really are; realistic
如意	rú yì	女	as one wants; according to one's wishes; ruyi scepter, a symbol of power and good fortune
如愿以偿	rú yuàn yǐ cháng	女	to have one's wish fulfilled
如醉如痴	rú zuì rú chī	女	lit. as if drunk and stupefied (idiom); intoxicated by sth; obsessed with
儒家	Rú jiā	亻	Confucian school, founded by Confucius 子 (551-479 BC) and Mencius 子 (c. 372-c. 289 BC)
儒学	Rú xué	亻	Confucianism
入场	rù chǎng	入	to enter the venue for a meeting; to enter into an examination; to enter a stadium, arena etc
入场券	rù chǎng quàn	入	admission ticket
入境	rù jìng	入	to enter a country
入侵	rù qīn	入	to invade
入手	rù shǒu	入	to begin (with ...) (typically used in a structure such as 从 + {noun} + 手: "to begin with {noun}; to take {noun} as one's starting point"); to receive; to obtain; to buy
入选	rù xuǎn	入	to be included among those selected for
软弱	ruǎn ruò	车	weak; feeble; flabby
软实力	ruǎn shí lì	车	soft power (in international relations)
瑞雪	ruì xuě	王	timely snow
润	rùn	氵	moist; glossy; sleek; to moisten; to lubricate; to embellish; to enhance
若干	ruò gān	艹	a certain number or amount; how many?; how much?
弱点	ruò diǎn	弓	weak point; failing
弱势	ruò shì	弓	vulnerable; weak
撒	sā	扌	to let go; to cast; to let loose
撒谎	sā huǎng	扌	to tell lies
赛车	sài chē	贝	auto race; cycle race; race car
赛跑	sài pǎo	贝	race (running); to race (running)
三番五次	sān fān wǔ cì	一	over and over again (idiom)
三角	sān jiǎo	一	triangle
三维	sān wéi	一	three-dimensional; 3D
散布	sàn bù	攵	to disseminate
散发	sàn fā	攵	to distribute; to emit; to issue
桑拿	sāng ná	木	sauna (loanword)
嗓子	sǎng zi	口	throat; voice
丧生	sàng shēng	十	to die; to lose one's life
骚乱	sāo luàn	马	disturbance; riot; to create a disturbance
骚扰	sāo rǎo	马	to disturb; to cause a commotion; to harass
扫除	sǎo chú	扌	to sweep; to clean with a brush; to sweep away (often fig.)
扫描	sǎo miáo	扌	to scan
扫墓	sǎo mù	扌	to sweep a grave (and pay one's respects to the dead person)
扫兴	sǎo xìng	扌	to spoil things; to dampen spirits; to feel deflated; to be dispirited
嫂子	sǎo zi	女	(coll.) older brother's wife; sister-in-law
僧人	sēng rén	亻	monk
杀害	shā hài	木	to murder
杀手	shā shǒu	木	killer; murderer; hit man
沙龙	shā lóng	氵	salon (loanword)
沙滩	shā tān	氵	beach; sandy shore
纱	shā	纟	cotton yarn; muslin
刹车	shā chē	刂	to brake (when driving); to stop; to switch off
砂糖	shā táng	石	granulated sugar
鲨鱼	shā yú	鱼	shark
傻瓜	shǎ guā	亻	idiot; fool
筛	shāi	⺮	(bound form) a sieve; to sieve; to sift; to filter; to eliminate through selection
筛选	shāi xuǎn	⺮	to filter
晒太阳	shài tài yáng	日	to be in the sun (getting warm or sunbathing etc); to put sth in the sun (e.g. to dry it)
山川	shān chuān	山	mountains and rivers; landscape
山顶	shān dǐng	山	hilltop
山冈	shān gāng	山	mound; small hill
山岭	shān lǐng	山	mountain ridge
山路	shān lù	山	mountain road
山寨	shān zhài	山	fortified hill village; mountain stronghold (esp. of bandits); (fig.) knockoff (goods)
删	shān	刂	to delete
删除	shān chú	刂	to delete; to cancel
煽动	shān dòng	火	to incite; to instigate
闪烁	shǎn shuò	门	flickering; twinkling; evasive
善	shàn	口	good (virtuous); benevolent; well-disposed
善意	shàn yì	口	goodwill; benevolence; kindness
擅长	shàn cháng	扌	to be good at; to be expert in
擅自	shàn zì	扌	without permission
膳食	shàn shí	⺼	meals; food
赡养	shàn yǎng	贝	to support; to provide support for; to maintain
伤残	shāng cán	亻	disabled; maimed; crippled
伤感	shāng gǎn	亻	sad; emotional; sentimental
伤痕	shāng hén	亻	scar; bruise
伤脑筋	shāng nǎo jīn	亻	to be a real headache; to find sth a real headache; to beat one's brains
伤势	shāng shì	亻	condition of an injury
商贩	shāng fàn	口	trader; peddler
商贾	shāng gǔ	口	merchant
商讨	shāng tǎo	口	to discuss; to deliberate
上报	shàng bào	一	to report to one's superiors; to appear in the news; to reply to a letter
上场	shàng chǎng	一	on stage; to go on stage; to take the field
上调	shàng tiáo	一	to raise (prices); to adjust upwards
上方	shàng fāng	一	place above (it); upper part (of it)
上岗	shàng gǎng	一	to take up one's post; to go on duty; to take up a job
上火	shàng huǒ	一	to get angry; to suffer from excessive internal heat (TCM)
上空	shàng kōng	一	overhead; in the sky
上流	shàng liú	一	upper class
上期	shàng qī	一	previous period (week, month or quarter etc)
上任	shàng rèn	一	to take office; previous (incumbent); predecessor
上述	shàng shù	一	aforementioned; above-mentioned
上司	shàng si	一	boss; superior
上诉	shàng sù	一	to appeal (a judicial case); appeal
上头	shàng tóu	一	(of alcohol) to go to one's head; (old) (of a bride-to-be) to bind one's hair into a bun; (of a prostitute) to receive a patron for the first time
上限	shàng xiàn	一	upper bound
上旬	shàng xún	一	first third of a month
上瘾	shàng yǐn	一	to get into a habit; to become addicted
上映	shàng yìng	一	to screen; to show (a movie)
上游	shàng yóu	一	upper reaches (of a river); upper level; upper echelon
尚	shàng	⺌	still; yet; to value
尚未	shàng wèi	⺌	not yet; still not
捎	shāo	扌	to bring sth to sb; to deliver
烧毁	shāo huǐ	火	to burn; to burn down
烧烤	shāo kǎo	火	barbecue; to roast
稍后	shāo hòu	禾	in a little while; in a moment; later on
稍候	shāo hòu	禾	to wait a moment
稍稍	shāo shāo	禾	somewhat; a little; slightly
少不了	shǎo bu liǎo	小	cannot do without; to be unavoidable; are bound to be many
少见	shǎo jiàn	小	rare; seldom seen; (formal) it's a rare pleasure to see you
少量	shǎo liàng	小	a smidgen; a little bit; a few
少林寺	Shào lín Sì	小	Shaolin Temple, Buddhist monastery famous for its kung fu monks
少女	shào nǚ	小	girl; young lady
少有	shǎo yǒu	小	rare; infrequent
奢侈	shē chǐ	大	luxurious; extravagant
奢望	shē wàng	大	an extravagant hope; to have excessive expectations
设	shè	讠	to set up; to put in place; (math.) given; suppose; if
设定	shè dìng	讠	to set; to set up; to install
设法	shè fǎ	讠	to try; to make an attempt; to think of a way (to accomplish sth)
社会主义	shè huì zhǔ yì	礻	socialism
社交	shè jiāo	礻	interaction; social contact
社论	shè lùn	礻	editorial (in a newspaper)
社团	shè tuán	礻	association; society; group
涉嫌	shè xián	氵	to be a suspect (in a crime); to be suspected of
摄氏度	Shè shì dù	扌	°C (degrees Celsius)
申办	shēn bàn	田	to apply for; to bid for
申报	shēn bào	田	to report (to the authorities); to declare (to customs)
申领	shēn lǐng	田	to apply (for license, visa etc)
伸手	shēn shǒu	亻	to reach out with one's hand; to hold out a hand; (fig.) to beg
伸缩	shēn suō	亻	to lengthen and shorten; flexible; adjustable
伸张	shēn zhāng	亻	to uphold (e.g. justice or virtue); to promote
身不由己	shēn bù yóu jǐ	身	without the freedom to act independently (idiom); involuntary; not of one's own volition; in spite of oneself
身价	shēn jià	身	social status; price of a slave; price of a person (a sportsman etc)
身躯	shēn qū	身	body
身心	shēn xīn	身	body and mind; mental and physical
身影	shēn yǐng	身	silhouette; figure
身子	shēn zi	身	body; pregnancy; health
绅士	shēn shì	纟	gentleman
深奥	shēn ào	氵	profound; abstruse; recondite
深切	shēn qiè	氵	deeply felt; heartfelt; sincere
深情	shēn qíng	氵	deep emotion; deep feeling; deep love
深入人心	shēn rù rén xīn	氵	to enter deeply into people's hearts; to have a real impact on the people (idiom)
深受	shēn shòu	氵	to receive in no small measure
深思	shēn sī	氵	to ponder; to consider
深信	shēn xìn	氵	to believe firmly
深夜	shēn yè	氵	very late at night
深远	shēn yuǎn	氵	far-reaching; profound and long-lasting
甚至于	shèn zhì yú	甘	so much (that); even (to the extent that)
神气	shén qì	礻	expression; manner; vigorous
神圣	shén shèng	礻	divine; hallow; holy
神态	shén tài	礻	appearance; manner; bearing
神仙	shén xiān	礻	Daoist immortal; supernatural entity; (in modern fiction) fairy, elf, leprechaun etc
审	shěn	宀	to examine; to investigate; carefully
审定	shěn dìng	宀	to examine sth and make a decision; to screen; to evaluate
审核	shěn hé	宀	to audit; to investigate thoroughly
审美	shěn měi	宀	esthetics; appreciating the arts; taste
审判	shěn pàn	宀	a trial; to try sb
审批	shěn pī	宀	to examine and approve; to endorse
审视	shěn shì	宀	to look closely at; to examine
肾	shèn	⺼	kidney
渗	shèn	氵	to seep; to ooze; to horrify
渗透	shèn tòu	氵	(lit. and fig.) to permeate; to seep into; (of a product, idea etc) to penetrate (in a population)
慎重	shèn zhòng	忄	cautious; careful; prudent
升温	shēng wēn	十	to become hot; temperature rise; (fig.) to intensify
生机	shēng jī	生	opportunity to live; to reprieve from death; life force
生理	shēng lǐ	生	physiology
生命线	shēng mìng xiàn	生	lifeline
生怕	shēng pà	生	to fear; afraid; extremely nervous
生平	shēng píng	生	life (a person's whole life); in one's entire life
生前	shēng qián	生	(of a deceased) during one's life; while living
生死	shēng sǐ	生	life or death
生态	shēng tài	生	ecology
生物	shēng wù	生	organism; living creature; life form
生效	shēng xiào	生	to take effect; to go into effect
生涯	shēng yá	生	career; life (way in which sb lives); period of one's life
生硬	shēng yìng	生	stiff; harsh
生育	shēng yù	生	to bear; to give birth; to grow
声称	shēng chēng	士	to claim; to state; to proclaim
声望	shēng wàng	士	popularity; prestige
声誉	shēng yù	士	reputation; fame
牲畜	shēng chù	牛	domesticated animals; livestock
绳子	shéng zi	纟	cord; string; rope
省略	shěng lu:è	目	to leave out; an omission
省事	shěng shì	目	to simplify matters; to save trouble
圣贤	shèng xián	土	a sage; wise and holy man; virtuous ruler
胜出	shèng chū	⺼	to come out on top; to win (in an election, contest etc); success
胜任	shèng rèn	⺼	qualified; competent (professionally); to be up to a task
盛	chéng	皿	to hold; to contain; to ladle
盛大	shèng dà	皿	grand; majestic; magnificent
盛会	shèng huì	皿	pageant; distinguished meeting
盛开	shèng kāi	皿	blooming; in full flower
盛气凌人	shèng qì líng rén	皿	overbearing; arrogant bully
剩余	shèng yú	刂	remainder; surplus
尸体	shī tǐ	尸	dead body; corpse; carcass
失传	shī chuán	大	(of skills etc) to die out; lost; extinct
失控	shī kòng	大	to go out of control
失利	shī lì	大	to lose; to suffer defeat
失恋	shī liàn	大	to lose one's love; to break up (in a romantic relationship); to feel jilted
失灵	shī líng	大	out of order (of machine); not working properly; a failing (of a system)
失落	shī luò	大	to lose (sth); to drop (sth); to feel a sense of loss
失眠	shī mián	大	to suffer from insomnia
失明	shī míng	大	to lose one's eyesight; to become blind; blindness
失效	shī xiào	大	to fail; to lose effectiveness
失业率	shī yè lǜ	大	unemployment rate
失踪	shī zōng	大	to be missing; to disappear; unaccounted for
师范	shī fàn	巾	teacher-training; pedagogical; normal (school, e.g. Beijing Normal University)
师长	shī zhǎng	巾	military division level commander; teacher
师资	shī zī	巾	qualified teacher
施工	shī gōng	方	construction; to carry out construction or large-scale repairs
施加	shī jiā	方	to exert (effort or pressure)
施行	shī xíng	方	to put in place; to put into practice; to take effect
施压	shī yā	方	to pressure
狮子	shī zi	犭	lion
湿度	shī dù	氵	humidity level
湿润	shī rùn	氵	moist
十字路口	shí zì lù kǒu	十	crossroads; intersection
时不时	shí bù shí	日	from time to time
时段	shí duàn	日	time interval; work shift; time slot
时隔	shí gé	日	separated in time (usu. followed by a quantity of time)
时好时坏	shí hǎo shí huài	日	sometimes good, sometimes bad
时间表	shí jiān biǎo	日	schedule; timetable
时空	shí kōng	日	time and place; world of a particular locale and era; (physics) space-time
时髦	shí máo	日	in vogue; fashionable
时尚	shí shàng	日	fashion; fad; fashionable
时速	shí sù	日	speed per hour
实地	shí dì	宀	on-site
实话	shí huà	宀	truth
实话实说	shí huà shí shuō	宀	to tell the truth; to tell it as it is
实况	shí kuàng	宀	live (e.g. broadcast or recording); what is actually happening; scene
实事求是	shí shì qiú shì	宀	lit. to seek truth from facts (idiom); fig. to be practical and realistic
实体	shí tǐ	宀	entity; substance; thing that has a material existence (as opposed to a conceptual, virtual or online existence)
实物	shí wù	宀	material object; concrete object; original object
实质	shí zhì	宀	substance; essence
食宿	shí sù	食	board and lodging; room and board
食用	shí yòng	食	to eat; to consume; edible
史无前例	shǐ wú qián lì	口	unprecedented in history
使唤	shǐ huan	亻	to order sb around; (coll.) to handle (a draught animal, tool, machine etc); Taiwan pr. [shǐ huàn]
使命	shǐ mìng	亻	mission; long-term task to which one devotes oneself; a calling
使者	shǐ zhě	亻	emissary; envoy
士气	shì qì	士	morale
世代	shì dài	一	for many generations; generation; era
世故	shì gù	一	the ways of the world
世界级	shì jiè jí	一	world-class
世袭	shì xí	一	succession; inheritance; hereditary
市场经济	shì chǎng jīng jì	巾	market economy
示威	shì wēi	示	to demonstrate (as a protest); a demonstration; a military show of force
示意	shì yì	示	to hint; to indicate (an idea to sb)
似曾相识	sì céng xiāng shí	亻	déjà vu (the experience of seeing exactly the same situation a second time); seemingly familiar; apparently already acquainted
似是而非	sì shì ér fēi	亻	apparently right but actually wrong; specious (idiom)
事迹	shì jì	亅	deed; past achievement; important event of the past
事态	shì tài	亅	situation; existing state of affairs
事务	shì wù	亅	(political, economic etc) affairs; work; transaction (as in a computer database)
事务所	shì wù suǒ	亅	office; firm
事项	shì xiàng	亅	matter; item
事宜	shì yí	亅	matters; arrangements
侍候	shì hòu	亻	to serve; to wait upon
势必	shì bì	力	to be bound to; undoubtedly will
势不可当	shì bù kě dāng	力	impossible to resist (idiom); an irresistible force
势头	shì tóu	力	power; momentum; tendency
视察	shì chá	见	to inspect; an investigation
视角	shì jiǎo	见	angle from which one observes an object; (fig.) perspective; viewpoint; frame of reference; (cinematography) camera angle
视觉	shì jué	见	sight; vision; visual
视力	shì lì	见	vision; eyesight
视线	shì xiàn	见	line of sight
视野	shì yě	见	field of view; (fig.) outlook; perspective
试探	shì tàn	讠	to sound out; to probe; to feel out
试行	shì xíng	讠	to try out; to test
试用	shì yòng	讠	to try sth out; to be on probation
试用期	shì yòng qī	讠	trial period; probationary period
是非	shì fēi	日	right and wrong; quarrel
柿子	shì zi	木	persimmon
适度	shì dù	辶	moderately; appropriate
适量	shì liàng	辶	appropriate amount
适时	shì shí	辶	timely; apt to the occasion; in due course
适宜	shì yí	辶	suitable; appropriate
逝世	shì shì	辶	to pass away; to die
释放	shì fàng	釆	to release; to set free; to liberate (a prisoner)
嗜好	shì hào	口	hobby; indulgence; habit
识别	shí bié	讠	to distinguish; to discern; to identify; to recognize
收复	shōu fù	攵	to recover (lost territory etc); to recapture
收据	shōu jù	攵	receipt
收敛	shōu liǎn	攵	to dwindle; to vanish; to make vanish
收留	shōu liú	攵	to offer shelter; to have sb in one's care
收买	shōu mǎi	攵	to purchase; to bribe
收视率	shōu shì lǜ	攵	ratings (of a TV show)
收缩	shōu suō	攵	to pull back; to shrink; to contract
收支	shōu zhī	攵	cash flow; financial balance; income and expenditure
手臂	shǒu bì	手	arm; helper
手册	shǒu cè	手	manual; handbook
手动	shǒu dòng	手	manual; manually operated; manual gear-change
手脚	shǒu jiǎo	手	hand and foot; movement of limbs; action
手帕	shǒu pà	手	handkerchief
手枪	shǒu qiāng	手	pistol
手势	shǒu shì	手	gesture; sign; signal
手术室	shǒu shù shì	手	operating room
手头	shǒu tóu	手	on hand; at hand; one's financial situation
手腕	shǒu wàn	手	wrist; trickery; finesse
手艺	shǒu yì	手	craftmanship; workmanship; handicraft
手掌	shǒu zhǎng	手	palm
守候	shǒu hòu	宀	to wait for; to expect; to keep watch
守护	shǒu hù	宀	to guard; to protect
守株待兔	shǒu zhū dài tù	宀	lit. to guard a tree-stump, waiting for rabbits (idiom); to wait idly for opportunities; to trust to chance rather than show initiative
首创	shǒu chuàng	首	to create; original creation; to be the first to do sth
首府	shǒu fǔ	首	capital city of an autonomous region
首批	shǒu pī	首	first batch
首饰	shǒu shì	首	jewelry; head ornament
首要	shǒu yào	首	the most important; of chief importance
寿命	shòu mìng	寸	life span; life expectancy; lifetime (of a machine)
受过	shòu guò	又	to take the blame (for sb else)
受害	shòu hài	又	to suffer damage, injury etc; damaged; injured
受害人	shòu hài rén	又	victim
受贿	shòu huì	又	to accept a bribe
受惊	shòu jīng	又	startled
受苦	shòu kǔ	又	to suffer hardship
受理	shòu lǐ	又	to accept to hear a case; to handle (a service)
受骗	shòu piàn	又	to be cheated; to be taken in; to be hoodwinked
受益	shòu yì	又	to benefit from; profit
售价	shòu jià	口	selling price
售票	shòu piào	口	to sell tickets
授权	shòu quán	扌	to authorize
授予	shòu yǔ	扌	to award; to confer
书橱	shū chú	丨	bookcase
书籍	shū jí	丨	books; works
书记	shū ji	丨	secretary (chief official of a branch of a socialist or communist party); clerk; scribe
书面	shū miàn	丨	in writing; written
书写	shū xiě	丨	to write
抒情	shū qíng	扌	to express emotion; lyric
枢纽	shū niǔ	木	hub (e.g. of traffic network); hinge; pivot
梳	shū	木	a comb; to comb
梳理	shū lǐ	木	to comb; fig. to sort out
梳子	shū zi	木	comb
疏导	shū dǎo	疋	to dredge; to open up a path for; to remove obstructions
疏忽	shū hu	疋	to neglect; to overlook; negligence
疏散	shū sàn	疋	to scatter; to disperse; to evacuate
疏通	shū tōng	疋	to unblock; to dredge; to clear the way
舒畅	shū chàng	舌	happy; entirely free from worry
输家	shū jiā	车	loser (as opposed to winner 赢家)
输送	shū sòng	车	to transport; to convey; to deliver
输血	shū xuè	车	to transfuse blood; to give aid and support
输液	shū yè	车	intravenous infusion; to get put on an IV
赎	shú	贝	to redeem; to ransom
属性	shǔ xìng	尸	attribute; property
暑期	shǔ qī	日	summer vacation time
曙光	shǔ guāng	日	dawn; fig. the dawn of a new era
束缚	shù fù	木	to bind; to restrict; to tie
树立	shù lì	木	to set up; to establish
树木	shù mù	木	tree
树梢	shù shāo	木	the tip of a tree; treetop
树荫	shù yīn	木	shade of a tree; Taiwan pr. [shù yìn]
树枝	shù zhī	木	branch; twig
竖	shù	立	variant of 竖
数额	shù é	攵	amount; sum of money; fixed number
数据库	shù jù kù	攵	database
刷新	shuā xīn	刂	to renovate; to refurbish; to refresh (computer window)
耍	shuǎ	而	to play with; to wield; to act (cool etc)
耍赖	shuǎ lài	而	to act shamelessly; to refuse to acknowledge that one has lost the game, or made a promise etc; to act dumb
衰减	shuāi jiǎn	衣	to weaken; to attenuate
衰竭	shuāi jié	衣	organ failure; exhaustion; prostration (medicine)
衰老	shuāi lǎo	衣	to age; to deteriorate with age; old and weak
衰弱	shuāi ruò	衣	weak; feeble
衰退	shuāi tuì	衣	to decline; to fall; to drop
摔跤	shuāi jiāo	扌	to trip and fall; to wrestle; wrestling (sports)
甩	shuǎi	用	to throw; to fling; to swing
拴	shuān	扌	to tie up
涮	shuàn	氵	to rinse; to trick; to fool sb
双胞胎	shuāng bāo tāi	又	twin
双边	shuāng biān	又	bilateral
双向	shuāng xiàng	又	bidirectional; two-way; interactive
双赢	shuāng yíng	又	profitable to both sides; a win-win situation
双重	shuāng chóng	又	double
霜	shuāng	雨	frost; white powder or cream spread over a surface; frosting
爽快	shuǎng kuai	爻	refreshed; rejuvenated; frank and straightforward
谁知道	shéi zhī dào	讠	God knows...; Who would have imagined...?
水槽	shuǐ cáo	水	sink
水稻	shuǐ dào	水	rice; paddy
水管	shuǐ guǎn	水	water pipe
水壶	shuǐ hú	水	kettle; canteen; watering can
水货	shuǐ huò	水	smuggled goods; unauthorized goods
水晶	shuǐ jīng	水	crystal
水利	shuǐ lì	水	water conservancy; irrigation works
水灵灵	shuǐ líng líng	水	see 水灵
水龙头	shuǐ lóng tóu	水	faucet; tap
水落石出	shuǐ luò shí chū	水	as the water recedes, the rocks appear (idiom); the truth comes to light
水面	shuǐ miàn	水	water surface
水手	shuǐ shǒu	水	mariner; sailor; seaman
水温	shuǐ wēn	水	water temperature
水域	shuǐ yù	水	waters; body of water
水源	shuǐ yuán	水	water source; water supply; headwaters of a river
水涨船高	shuǐ zhǎng chuán gāo	水	the tide rises, the boat floats (idiom); fig. to change with the overall trend; to develop according to the situation
水准	shuǐ zhǔn	水	level (of achievement etc); standard; level (surveying)
税收	shuì shōu	禾	taxation
税务	shuì wù	禾	taxation services; state revenue service
睡袋	shuì dài	目	sleeping bag
顺便	shùn biàn	页	conveniently; in passing; without much extra effort
顺差	shùn chā	页	(trade or budget) surplus
顺畅	shùn chàng	页	smooth and unhindered; fluent
顺从	shùn cóng	页	obedient; to comply; to submit
顺理成章	shùn lǐ chéng zhāng	页	logical; only to be expected; rational and clearly structured (of text)
顺路	shùn lù	页	by the way; while out doing sth else; conveniently
顺其自然	shùn qí zì rán	页	to let nature take its course (idiom)
顺势	shùn shì	页	to take advantage; to seize an opportunity; in passing
顺手	shùn shǒu	页	easily; without trouble; while one is at it
顺心	shùn xīn	页	happy; satisfactory
顺应	shùn yìng	页	to comply; to conform to; in tune with; adapting to; to adjust to
顺着	shùn zhe	页	to follow; following; along
瞬间	shùn jiān	目	in an instant; in a flash
说白了	shuō bái le	讠	to speak frankly
说不上	shuō bu shàng	讠	to be unable to say or tell; to not be worth mentioning
说到底	shuō dào dǐ	讠	in the final analysis; in the end
说道	shuō dào	讠	to state; to say (the quoted words)
说干就干	shuō gàn jiù gàn	讠	to do what needs to be done, without delay
说谎	shuō huǎng	讠	to lie; to tell an untruth
说老实话	shuō lǎo shi huà	讠	to be honest; to tell the truth; to be frank
说起来	shuō qǐlái	讠	Say
说情	shuō qíng	讠	to intercede; to plead for sb else
说闲话	shuō xián huà	讠	to chat; to gossip
说真的	shuō zhēn de	讠	to tell the truth; honestly; in fact
硕果	shuò guǒ	石	major achievement; great work; triumphant success
丝	sī	一	silk; thread; trace
丝绸	sī chóu	一	silk cloth; silk
丝毫	sī háo	一	the slightest amount or degree; a bit
司法	sī fǎ	口	judicial; (administration of) justice
司空见惯	sī kōng jiàn guàn	口	a common occurrence (idiom)
司令	sī lìng	口	commanding officer
私房钱	sī fáng qián	禾	secret purse; secret stash of money
私家车	sī jiā chē	禾	private car
私立	sī lì	禾	private (company, school etc)
私事	sī shì	禾	personal matters
私下	sī xià	禾	in private
私营	sī yíng	禾	privately-owned; private
私有	sī yǒu	禾	private; privately-owned
私自	sī zì	禾	private; personal; secretly; without explicit approval
思路	sī lù	心	line of thought; way of thinking
思念	sī niàn	心	to think of; to long for; to miss
思前想后	sī qián xiǎng hòu	心	to consider past cause and future effect (idiom); to think over the past and future; to ponder over reasons and connection
思索	sī suǒ	心	to think deeply; to ponder
撕	sī	扌	to tear
死心	sǐ xīn	歹	to give up; to admit failure; to drop the matter
死心塌地	sǐ xīn tā dì	歹	to be hell-bent on; dead set on sth; unswerving
四合院	sì hé yuàn	囗	courtyard house with a fully enclosed courtyard (type of Chinese residence)
四季	sì jì	囗	four seasons, namely: spring 春, summer 夏, autumn 秋 and winter 冬
四面八方	sì miàn bā fāng	囗	in all directions; all around; far and near
寺庙	sì miào	寸	temple; monastery; shrine
饲料	sì liào	饣	feed; fodder
饲养	sì yǎng	饣	to raise; to rear
松绑	sōng bǎng	木	to untie; (fig.) to ease restrictions
松弛	sōng chí	木	to relax; relaxed; limp
耸立	sǒng lì	耳	to stand tall; to tower aloft
送别	sòng bié	辶	to farewell
搜查	sōu chá	扌	to search
搜集	sōu jí	扌	to gather; to collect
搜救	sōu jiù	扌	search and rescue
搜寻	sōu xún	扌	to search; to look for
艘	sōu	舟	classifier for ships; Taiwan pr. [sāo]
苏醒	sū xǐng	艹	to come to; to awaken; to regain consciousness
酥	sū	酉	flaky pastry; crunchy; limp
俗	sú	亻	custom; convention; popular
俗话	sú huà	亻	common saying; proverb
俗话说	sú huà shuō	亻	as the proverb says; as they say...
俗语	sú yǔ	亻	common saying; proverb; colloquial speech
素	sù	糸	raw silk; white; plain, unadorned
素不相识	sù bù xiāng shí	糸	to be total strangers (idiom)
素材	sù cái	糸	source material (in literature and art)
素描	sù miáo	糸	sketch
素食	sù shí	糸	vegetarian food; to eat a vegetarian diet
素养	sù yǎng	糸	(personal) accomplishment; attainment in self-cultivation
塑造	sù zào	土	to model; to mold; (fig.) to create (a character, a market, an image etc)
诉苦	sù kǔ	讠	to grumble; to complain; grievance
诉说	sù shuō	讠	to recount; to tell of; to relate
诉讼	sù sòng	讠	lawsuit
蒜	suàn	艹	garlic
算计	suàn ji	⺮	to reckon; to calculate; to plan
算盘	suàn pán	⺮	abacus; plan; scheme
算账	suàn zhàng	⺮	(accounting) to balance the books; to do the accounts; (fig.) to settle an account; to get one's revenge
虽说	suī shuō	虫	though; although
随处可见	suí chù kě jiàn	阝	can be seen everywhere
随大溜	suí dà liù	阝	to follow the crowd; going with the tide
随机	suí jī	阝	according to the situation; pragmatic; random
随即	suí jí	阝	immediately; presently; following which
随身	suí shēn	阝	to (carry) on one's person; to (take) with one
随时随地	suí shí suí dì	阝	anytime and anywhere
随心所欲	suí xīn suǒ yù	阝	to follow one's heart's desires; to do as one pleases (idiom)
遂心	suì xīn	辶	to one's liking
隧道	suì dào	阝	tunnel
损	sǔn	扌	to decrease; to lose; to damage; to harm; (coll.) to ridicule; to deride
损坏	sǔn huài	扌	to damage; to injure
损人利己	sǔn rén lì jǐ	扌	harming others for one's personal benefit (idiom); personal gain to the detriment of others
损伤	sǔn shāng	扌	to harm; to damage; to injure
缩	suō	纟	to withdraw; to pull back; to contract
缩水	suō shuǐ	纟	to shrink (in the wash); fig. to shrink (of profits etc)
缩影	suō yǐng	纟	miniature version of sth; microcosm; epitome
所属	suǒ shǔ	户	one's affiliation (i.e. the organization one is affiliated with); subordinate (i.e. those subordinate to oneself); belonging to
所谓	suǒ wèi	户	so-called; what is called
所作所为	suǒ zuò suǒ wéi	户	one's conduct and deeds
索赔	suǒ péi	糸	to ask for compensation; to claim damages; claim for damages
索取	suǒ qǔ	糸	to ask; to demand
索性	suǒ xìng	糸	you might as well (do it); simply; just
锁定	suǒ dìng	钅	to lock (a door); to close with a latch; to lock into place
他人	tā rén	亻	another person; sb else; other people
塌	tā	土	to collapse; to droop; to settle down
拓宽	tuò kuān	扌	to broaden
拓展	tuò zhǎn	扌	to expand (one's client base, outlook etc)
踏上	tà shàng	足	to set foot on; to step on or into
胎	tāi	⺼	fetus; classifier for litters (of puppies etc); padding (in clothing or bedding)
胎儿	tāi ér	⺼	unborn child; fetus; embryo
台球	tái qiú	口	billiards
太极	Tài jí	大	the Absolute or Supreme Ultimate, the source of all things according to some interpretations of Chinese mythology
太极拳	tài jí quán	大	shadowboxing or Taiji, T'aichi or T'aichichuan; traditional form of physical exercise or relaxation; a martial art
太平	tài píng	大	peace and security
泰斗	tài dǒu	氺	(abbr. for 斗) distinguished figure; doyen; revered authority
贪	tān	贝	to have a voracious desire for; to covet; greedy
贪婪	tān lán	贝	avaricious; greedy; rapacious
贪玩儿	tān wánr5	贝	Greedy
贪污	tān wū	贝	to be corrupt; corruption; to embezzle
摊	tān	扌	to spread out; vendor's stand
瘫	tān	疒	paralyzed
瘫痪	tān huàn	疒	paralysis; be paralyzed (body, transportation, etc)
坛	tán	土	platform; rostrum; altar
谈不上	tán bu shàng	讠	to be out of the question
谈到	tán dào	讠	to refer to; to speak about; to talk about
谈论	tán lùn	讠	to discuss; to talk about
谈起	tán qǐ	讠	to mention; to speak of; to talk about
痰	tán	疒	phlegm; spittle
坦白	tǎn bái	土	honest; forthcoming; to confess
坦诚	tǎn chéng	土	candid; frank; plain dealing
坦克	tǎn kè	土	tank (military vehicle) (loanword)
坦率	tǎn shuài	土	frank (discussion); blunt; open
坦然	tǎn rán	土	calm; undisturbed
毯子	tǎn zi	毛	blanket
炭	tàn	火	wood charcoal; coal
探	tàn	扌	to explore; to search out; to scout
探测	tàn cè	扌	to probe; to survey
探亲	tàn qīn	扌	to go home to visit one's family
探求	tàn qiú	扌	to seek; to pursue; to investigate
探望	tàn wàng	扌	to visit; to call on sb; to look around
探险	tàn xiǎn	扌	to explore; to go on an expedition; adventure
碳	tàn	石	carbon (chemistry)
汤圆	tāng yuán	氵	boiled or deep-fried balls of glutinous rice flour, usually eaten during Lantern Festival
堂	táng	土	(main) hall; large room for a specific purpose; relationship between cousins etc on the paternal side of a family
糖果	táng guǒ	米	candy
糖尿病	táng niào bìng	米	diabetes; diabetes mellitus
倘若	tǎng ruò	亻	if; supposing; in case
淌	tǎng	氵	to drip; to trickle; to shed (tears)
烫	tàng	火	to scald; to burn (by scalding); to blanch (cooking)
掏钱	tāo qián	扌	to pay; to spend money; to fork out
滔滔不绝	tāo tāo bù jué	氵	unceasing torrent (idiom); talking non-stop; gabbling forty to the dozen
逃避	táo bì	辶	to escape; to evade; to avoid
逃生	táo shēng	辶	to flee for one's life
逃亡	táo wáng	辶	to flee; flight (from danger); fugitive
陶瓷	táo cí	阝	pottery and porcelain; ceramics
陶冶	táo yě	阝	lit. to fire pots and smelt metal; fig. to educate
陶醉	táo zuì	阝	to be infatuated with; to be drunk with; to be enchanted with; to revel in
淘	táo	氵	to wash; to clean out; to cleanse
淘气	táo qì	氵	naughty; mischievous
淘汰	táo tài	氵	to wash out; (fig.) to cull; to weed out
讨	tǎo	讠	to invite; to provoke; to demand or ask for
讨好	tǎo hǎo	讠	to get the desired outcome; to win favor by fawning on sb; to curry favor with
讨价还价	tǎo jià huán jià	讠	to haggle over price; to bargain
讨人喜欢	tǎo rén xǐ huan	讠	to attract people's affection; charming; delightful
特产	tè chǎn	牛	special local product; (regional) specialty
特例	tè lì	牛	special case; isolated example
特权	tè quán	牛	prerogative; privilege; privileged
特邀	tè yāo	牛	special invitation
特长	tè cháng	牛	personal strength; one's special ability or strong points
特制	tè zhì	牛	special; unique
特质	tè zhì	牛	characteristic; special quality
腾	téng	⺼	(bound form) to gallop; to prance; (bound form) to soar; to hover; to make room; to clear out; to vacate
藤椅	téng yǐ	艹	rattan chair
剔除	tī chú	刂	to reject; to discard; to get rid of
梯子	tī zi	木	ladder; stepladder
提拔	tí bá	扌	to promote to a higher job; to select for promotion
提防	dī fang	扌	to guard against; to be vigilant; watch you don't (slip)
提炼	tí liàn	扌	to extract (ore, minerals etc); to refine; to purify
提名	tí míng	扌	to nominate
提速	tí sù	扌	to increase the specified cruising speed; to pick up speed; to speed up
提心吊胆	tí xīn diào dǎn	扌	(saying) to be very scared and on edge
提议	tí yì	扌	proposal; suggestion; to propose
提早	tí zǎo	扌	ahead of schedule; sooner than planned; to bring forward (to an earlier time)
体谅	tǐ liàng	亻	to empathize; to allow (for sth); to show understanding
体面	tǐ miàn	亻	dignity; prestige; face; honorable; creditable; (of sb's appearance) presentable; respectable
体能	tǐ néng	亻	physical capability; stamina
体贴	tǐ tiē	亻	considerate (of other people's needs)
体温	tǐ wēn	亻	(body) temperature
体系	tǐ xì	亻	system; setup
体制	tǐ zhì	亻	system; organization
体质	tǐ zhì	亻	constitution
剃	tì	刂	to shave
替换	tì huàn	曰	to exchange; to replace; to substitute for
替身	tì shēn	曰	stand-in; substitute; body double
天地	tiān dì	大	heaven and earth; world; scope
天鹅	tiān é	大	swan
天分	tiān fèn	大	natural gift; talent
天赋	tiān fù	大	gift; innate skill
天经地义	tiān jīng dì yì	大	lit. heaven's law and earth's principle (idiom); fig. right and proper; right and unalterable; a matter of course
天平	tiān píng	大	scales (to weigh things)
天桥	tiān qiáo	大	overhead walkway; pedestrian bridge
天生	tiān shēng	大	nature; disposition; innate
天使	tiān shǐ	大	angel
天线	tiān xiàn	大	antenna; mast; connection with high-ranking officials
天性	tiān xìng	大	nature; innate tendency
天长地久	tiān cháng dì jiǔ	大	enduring while the world lasts (idiom); eternal
天主教	Tiān zhǔ jiào	大	Catholicism
添加	tiān jiā	氵	to add; to increase
甜美	tián měi	甘	sweet; pleasant; happy
甜蜜	tián mì	甘	sweet; happy
甜头	tián tou	甘	sweet taste (of power, success etc); benefit
填补	tián bǔ	土	to fill a gap; to fill in a blank (on a form); to overcome a deficiency
填充	tián chōng	土	to fill up; to stuff; to fill in a blank space
填写	tián xiě	土	to fill in a form; to write data in a box (on a questionnaire or web form)
舔	tiǎn	舌	to lick; to lap
挑起	tiǎo qǐ	扌	to provoke; to stir up; to incite
挑剔	tiāo ti	扌	picky; fussy
挑衅	tiǎo xìn	扌	to provoke; provocation
条款	tiáo kuǎn	木	clause (of contract or law)
条例	tiáo lì	木	regulations; rules; code of conduct; ordinances; statutes
条约	tiáo yuē	木	treaty; pact
跳槽	tiào cáo	足	to change jobs; job-hopping
跳动	tiào dòng	足	to throb; to pulse; to bounce
跳伞	tiào sǎn	足	to parachute; to bail out; parachute jumping
跳跃	tiào yuè	足	to jump; to leap; to bound
帖子	tiě zi	巾	card; invitation; message
贴近	tiē jìn	贝	to press close to; to snuggle close; intimate
贴切	tiē qiè	贝	close-fitting; closest (translation)
听从	tīng cóng	口	to listen and obey; to comply with; to heed
听话	tīng huà	口	to do what one is told; obedient
停车位	tíng chē wèi	亻	parking space; parking spot
停电	tíng diàn	亻	to have a power failure; power cut
停顿	tíng dùn	亻	to halt; to break off; pause (in speech)
停放	tíng fàng	亻	to park (a car etc); to moor (a boat etc); to leave sth (in a place)
停泊	tíng bó	亻	to anchor; anchorage; mooring (of a ship)
停业	tíng yè	亻	to cease trading (temporarily or permanently); to close down
通畅	tōng chàng	辶	unobstructed; clear; (of writing or thinking) coherent; fluent
通车	tōng chē	辶	to open to traffic (e.g. new bridge, rail line etc); (of a locality) to have a transportation service; (Tw) to commute
通风	tōng fēng	辶	airy; ventilation; to ventilate
通告	tōng gào	辶	to announce; to give notice; announcement
通缉	tōng jī	辶	to order the arrest of sb as criminal; to list as wanted
通顺	tōng shùn	辶	smooth; clear and coherent
通俗	tōng sú	辶	common; everyday; average
通通	tōng tōng	辶	all; entire; complete
通往	tōng wǎng	辶	to lead to
通宵	tōng xiāo	辶	all night; throughout the night
通行证	tōng xíng zhèng	辶	a pass (authority to enter); a laissez-passer or safe conduct
同伴	tóng bàn	口	companion; comrade; fellow
同步	tóng bù	口	synchronous; to synchronize; to keep step with
同等	tóng děng	口	equal to; having the same social class or status
同感	tóng gǎn	口	(have the) same feeling; similar impression; common feeling
同伙	tóng huǒ	口	colleague; co-conspirator; accomplice
同类	tóng lèi	口	similar; same type; alike
同盟	tóng méng	口	alliance
同年	tóng nián	口	the same year
同人	tóng rén	口	people from the same workplace or profession; co-worker; colleague
同志	tóng zhì	口	comrade; (slang) homosexual
同舟共济	tóng zhōu gòng jì	口	cross a river in the same boat (idiom); fig. having common interests; obliged to collaborate towards common goals
铜	tóng	钅	copper (chemistry); see also 红铜
统筹	tǒng chóu	纟	an overall plan; to plan an entire project as a whole
统统	tǒng tǒng	纟	totally
统治	tǒng zhì	纟	to rule (a country); to govern; rule
捅	tǒng	扌	to stab; to poke; to prod
桶	tǒng	木	bucket; (trash) can; barrel (of oil etc)
筒	tǒng	⺮	tube; cylinder; to encase in sth cylindrical (such as hands in sleeves etc)
痛心	tòng xīn	疒	grieved; pained
偷看	tōu kàn	亻	to peep; to peek; to steal a glance
偷窥	tōu kuī	亻	to peep; to peek; to act as voyeur
偷懒	tōu lǎn	亻	to goof off; to be lazy
头部	tóu bù	大	head
头顶	tóu dǐng	大	top of the head
头号	tóu hào	大	first rate; top rank; number one
头条	tóu tiáo	大	lead story (on the news)
头头是道	tóu tóu shì dào	大	clear and logical
头衔	tóu xián	大	title; rank; appellation
头晕	tóu yūn	大	dizzy
投奔	tóu bèn	扌	to seek shelter; to seek asylum
投稿	tóu gǎo	扌	to submit articles for publication; to contribute (writing)
投机	tóu jī	扌	to speculate (on financial markets); opportunistic; congenial
投降	tóu xiáng	扌	to surrender; surrender
投射	tóu shè	扌	to throw (a projectile); to cast (light)
投身	tóu shēn	扌	to throw oneself into sth
透彻	tòu chè	辶	penetrating; thorough; incisive
透过	tòu guò	辶	to pass through; to penetrate; by means of
透气	tòu qì	辶	to flow freely (of air); to ventilate; to breathe (of fabric etc)
透支	tòu zhī	辶	(banking) to overdraw; to take out an overdraft; an overdraft
凸	tū	凵	to stick out; protruding; convex
凸显	tū xiǎn	凵	to present clearly; to give prominence to; to magnify
秃	tū	禾	bald; blunt
突发	tū fā	穴	to occur suddenly
突击	tū jī	穴	sudden and violent attack; assault; fig. rushed job
突破口	tū pò kǒu	穴	breach; gap; breakthrough point
突如其来	tū rú qí lái	穴	to arise abruptly; to arrive suddenly; happening suddenly
图表	tú biǎo	囗	chart; diagram
图像	tú xiàng	囗	image; picture; graphic
图形	tú xíng	囗	picture; figure; diagram
图纸	tú zhǐ	囗	blueprint; drawing; design plans
徒步	tú bù	彳	to be on foot
屠杀	tú shā	尸	to massacre; to slaughter
土匪	tǔ fěi	土	bandit
土壤	tǔ rǎng	土	soil
土生土长	tǔ shēng tǔ zhǎng	土	locally born and bred; indigenous; home-grown
涂	tú	氵	to apply (paint etc); to smear; to daub
团伙	tuán huǒ	囗	(criminal) gang; gang member; accomplice
团聚	tuán jù	囗	to reunite; to have a reunion
团员	tuán yuán	囗	member; group member
团圆	tuán yuán	囗	to have a reunion
推测	tuī cè	扌	speculation; to conjecture; to surmise
推辞	tuī cí	扌	to decline (an appointment, invitation etc)
推断	tuī duàn	扌	to infer; to deduce; to predict
推翻	tuī fān	扌	to overthrow
推荐	tuī jiàn	扌	to recommend; recommendation
推理	tuī lǐ	扌	reasoning; inference; to infer
推敲	tuī qiāo	扌	to think over
推算	tuī suàn	扌	to calculate; to reckon; to extrapolate (in calculation)
推卸	tuī xiè	扌	to avoid (esp. responsibility); to shift (the blame); to pass the buck
推选	tuī xuǎn	扌	to elect; to choose
推移	tuī yí	扌	(of time) to elapse or pass; (of a situation) to develop or evolve
颓废	tuí fèi	页	decadent; dispirited; depressed
退回	tuì huí	辶	to return (an item); to send back; to go back
退却	tuì què	辶	to retreat; to shrink back
退让	tuì ràng	辶	to move aside; to get out of the way; to back down
退缩	tuì suō	辶	to shrink back; to cower
退休金	tuì xiū jīn	辶	retirement pay; pension
退学	tuì xué	辶	to quit school
退役	tuì yì	辶	(of military personnel or athletes) to retire; (of outdated equipment) to be decommissioned
屯	tún	屮	to station (soldiers); to store up; village
托付	tuō fù	扌	to entrust
拖累	tuō lěi	扌	to encumber; to be a burden on; to implicate
拖欠	tuō qiàn	扌	in arrears; behind in payments; to default on one's debts
拖延	tuō yán	扌	to delay; to put off; to procrastinate
脱节	tuō jié	⺼	to come apart
脱口而出	tuō kǒu ér chū	⺼	to blurt out; to let slip (an indiscreet remark)
脱落	tuō luò	⺼	to drop off; to come off; to lose (hair etc)
脱身	tuō shēn	⺼	to get away; to escape (from obligations); to free oneself
脱颖而出	tuō yǐng ér chū	⺼	to reveal one's talent (idiom); to rise above others; to distinguish oneself
驮	tuó	马	variant of 驮
妥	tuǒ	女	suitable; adequate; ready
妥当	tuǒ dang	女	appropriate; proper; ready
妥善	tuǒ shàn	女	appropriate; proper
妥协	tuǒ xié	女	to compromise; to reach terms; a compromise
唾液	tuò yè	口	saliva
挖掘	wā jué	扌	to excavate; to dig; to unearth
挖苦	wā kǔ	扌	to speak sarcastically; to make cutting remarks; also pr. [wā ku]
瓦	wǎ	瓦	roof tile; abbr. for 特
歪	wāi	止	askew; at a crooked angle; devious
歪曲	wāi qū	止	to distort; to misrepresent
外表	wài biǎo	夕	external; outside; outward appearance
外公	wài gōng	夕	(coll.) mother's father; maternal grandfather
外号	wài hào	夕	nickname
外籍	wài jí	夕	foreign (i.e. of foreign nationality)
外贸	wài mào	夕	foreign trade
外貌	wài mào	夕	profile; appearance
外婆	wài pó	夕	(coll.) mother's mother; maternal grandmother
外企	wài qǐ	夕	foreign enterprise; company established in mainland China with direct investment from foreign entities or from investors in Taiwan, Macao or Hong Kong; abbr. for 外资企业
外星人	wài xīng rén	夕	space alien; extraterrestrial
外行	wài háng	夕	layman; amateur
外形	wài xíng	夕	figure; shape; external form
外援	wài yuán	夕	foreign aid; external aid; (sports) foreign player
丸	wán	丶	ball; pellet; pill
完备	wán bèi	宀	faultless; complete; perfect
完毕	wán bì	宀	to finish; to end; to complete
完蛋	wán dàn	宀	(coll.) to be done for
完好	wán hǎo	宀	intact; in good condition
玩耍	wán shuǎ	王	to play (as children do); to amuse oneself
玩意儿	wán yì r	王	erhua variant of 玩意; toy; thing
顽固	wán gù	页	stubborn; obstinate
挽	wǎn	扌	to pull; to draw (a cart or a bow); to roll up
挽回	wǎn huí	扌	to retrieve; to redeem
挽救	wǎn jiù	扌	to save; to remedy; to rescue
惋惜	wǎn xī	忄	to regret; to feel that it is a great pity; to feel sorry for sb
晚间	wǎn jiān	日	evening; night
晚年	wǎn nián	日	one's later years
晚期	wǎn qī	日	later period; end stage; terminal
万分	wàn fēn	一	very much; extremely; one ten thousandth part
万古长青	wàn gǔ cháng qīng	一	remain fresh; last forever; eternal
万能	wàn néng	一	omnipotent; all-purpose; universal
万万	wàn wàn	一	absolutely; wholly
万无一失	wàn wú yī shī	一	surefire; absolutely safe (idiom)
汪洋	wāng yáng	氵	vast body of water
亡羊补牢	wáng yáng bǔ láo	亠	lit. to mend the pen after sheep are lost (idiom); fig. to act belatedly; better late than never
王国	wáng guó	王	kingdom; realm
王牌	wáng pái	王	trump card
网点	wǎng diǎn	网	(computing) node in a network; (commerce) sales outlet; branch
网民	wǎng mín	网	web user; netizen
往常	wǎng cháng	彳	usual; customary
往返	wǎng fǎn	彳	to go back and forth; to go to and fro; to do a round trip
往日	wǎng rì	彳	former days; the past
往事	wǎng shì	彳	past events; former happenings
妄想	wàng xiǎng	女	to attempt vainly; a vain attempt; delusion
忘不了	wàng bù liǎo	心	cannot forget
忘掉	wàng diào	心	to forget
旺	wàng	日	prosperous; flourishing; (of flowers) blooming
旺季	wàng jì	日	busy season; peak period; see also 季
旺盛	wàng shèng	日	vigorous; exuberant
望	wàng	月	full moon; to hope; to expect
望远镜	wàng yuǎn jìng	月	binoculars; telescope
危及	wēi jí	㔾	to endanger; to jeopardize; a danger (to life, national security etc)
危急	wēi jí	㔾	critical; desperate (situation)
威风	wēi fēng	女	might; awe-inspiring authority; impressive
威力	wēi lì	女	might; formidable power
威慑	wēi shè	女	to cower by military force; deterrence
威信	wēi xìn	女	prestige; reputation; trust
萎缩	wěi suō	艹	to wither; to dry up (of a plant); to atrophy (of muscle, social custom etc)
微不足道	wēi bù zú dào	彳	negligible; insignificant
微观	wēi guān	彳	micro-; subatomic
微妙	wēi miào	彳	subtle
微弱	wēi ruò	彳	weak; faint; feeble
微型	wēi xíng	彳	miniature; micro-; tiny
围墙	wéi qiáng	囗	perimeter wall; fence
违背	wéi bèi	辶	to go against; to be contrary to; to violate
违约	wéi yuē	辶	to break a promise; to violate an agreement; to default (on a loan or contract)
违章	wéi zhāng	辶	to break the rules; to violate regulations
唯	wéi	口	only; alone; -ism (in Chinese, a prefix, often combined with a suffix such as 主义 or 论, e.g. 唯理论, rationalism)
唯独	wéi dú	口	only; just (i.e. it is only that...); all except
伪造	wěi zào	亻	to forge; to fake; to counterfeit
伪装	wěi zhuāng	亻	to pretend to be (asleep etc); to disguise oneself as; pretense
尾气	wěi qì	尸	exhaust; emissions
尾声	wěi shēng	尸	coda; epilogue; end
纬度	wěi dù	纟	latitude
委屈	wěi qu	女	to feel wronged; to cause sb to feel wronged; grievance
委婉	wěi wǎn	女	tactful; euphemistic; (of voice etc) suave
委员	wěi yuán	女	committee member
委员会	wěi yuán huì	女	committee
卫视	wèi shì	乛	satellite TV (abbr. for 卫星电视)
为人	wéi rén	丶	to conduct oneself; behavior; conduct; personal character
未	wèi	木	not yet; did not; have not
未成年人	wèi chéng nián rén	木	minor (i.e. person under 18)
未经	wèi jīng	木	not having undergone; without (having gone though a certain process)
未免	wèi miǎn	木	unavoidably; can't help; really
未知数	wèi zhī shù	木	unknown quantity
位子	wèi zi	亻	place; seat
味精	wèi jīng	口	monosodium glutamate (MSG)
畏惧	wèi jù	田	to fear; to dread; foreboding
畏缩	wèi suō	田	to cower; to flinch; to quail
胃口	wèi kǒu	⺼	appetite; liking
喂养	wèi yǎng	口	to feed (a child, domestic animal etc); to keep; to raise (an animal)
慰劳	wèi láo	心	to show appreciation (by kind words, small gifts etc); to comfort
温度计	wēn dù jì	氵	thermometer; thermograph
温泉	wēn quán	氵	hot spring; spa; onsen
温柔	wēn róu	氵	gentle and soft; tender; sweet (commonly used to describe a girl or woman)
温室	wēn shì	氵	greenhouse
温习	wēn xí	氵	to review (a lesson etc)
温馨	wēn xīn	氵	comfort; soft and fragrant; warm
瘟疫	wēn yì	疒	plague; pestilence
文	wén	文	language; culture; writing
文具	wén jù	文	stationery; item of stationery (pen, pencil, eraser, pencil sharpener etc)
文科	wén kē	文	liberal arts; humanities
文盲	wén máng	文	illiterate
文凭	wén píng	文	diploma
文人	wén rén	文	scholar; literati
文物	wén wù	文	cultural relic; historical relic
文献	wén xiàn	文	document
文雅	wén yǎ	文	elegant; refined
闻名	wén míng	门	well-known; famous; renowned
蚊帐	wén zhàng	虫	mosquito net
蚊子	wén zi	虫	mosquito
吻	wěn	口	kiss; to kiss; mouth
吻合	wěn hé	口	to be a good fit; to be identical with; to adjust oneself to
紊乱	wěn luàn	糸	disorder; chaos
稳固	wěn gù	禾	stable; steady; firm
稳健	wěn jiàn	禾	firm; stable and steady
稳妥	wěn tuǒ	禾	dependable
稳重	wěn zhòng	禾	steady; earnest; staid
问卷	wèn juàn	门	questionnaire
问世	wèn shì	门	to be published; to come out
窝	wō	穴	nest; pit or hollow on the human body; lair
卧	wò	臣	to lie; to crouch
污秽	wū huì	氵	nasty; sordid; filthy
呜咽	wū yè	口	to sob; to whimper
巫婆	wū pó	工	witch; sorceress; female shaman
屋顶	wū dǐng	尸	roof
无比	wú bǐ	无	incomparable; matchless
无不	wú bù	无	none lacking; none missing; everything is there
无偿	wú cháng	无	free; no charge; at no cost
无敌	wú dí	无	unequalled; without rival; a paragon
无恶不作	wú è bù zuò	无	not to shrink from any crime (idiom); to commit any imaginable misdeed
无非	wú fēi	无	only; nothing else
无辜	wú gū	无	innocent; innocence; not guilty (law)
无故	wú gù	无	without cause or reason
无关紧要	wú guān jǐn yào	无	indifferent; insignificant
无话可说	wú huà kě shuō	无	to have nothing to say (idiom)
无济于事	wú jì yú shì	无	(idiom) to no avail; of no use
无家可归	wú jiā kě guī	无	homeless
无精打采	wú jīng dǎ cǎi	无	dispirited and downcast (idiom); listless; in low spirits; washed out
无可奉告	wú kě fèng gào	无	(idiom) "no comment"
无可厚非	wú kě hòu fēi	无	see 非
无可奈何	wú kě nài hé	无	have no way out; have no alternative; abbr. to 无奈
无理	wú lǐ	无	irrational; unreasonable
无力	wú lì	无	powerless; lacking strength
无论如何	wú lùn rú hé	无	whatever the case; in any event; no matter what
无能	wú néng	无	incompetence; inability; incapable
无能为力	wú néng wéi lì	无	impotent (idiom); powerless; helpless
无情	wú qíng	无	pitiless; ruthless; merciless
无情无义	wú qíng wú yì	无	completely lacking any feeling or sense of justice (idiom); cold and ruthless
无穷	wú qióng	无	endless; boundless; inexhaustible
无私	wú sī	无	selfless; unselfish; disinterested
无所事事	wú suǒ shì shì	无	to have nothing to do; to idle one's time away (idiom)
无所作为	wú suǒ zuò wéi	无	attempting nothing and accomplishing nothing (idiom); without any initiative or drive; feckless
无条件	wú tiáo jiàn	无	unconditional
无微不至	wú wēi bù zhì	无	in every possible way (idiom); meticulous
无线	wú xiàn	无	wireless
无线电	wú xiàn diàn	无	wireless
无形	wú xíng	无	incorporeal; virtual; formless
无形中	wú xíng zhōng	无	imperceptibly; virtually
无须	wú xū	无	need not; not obliged to; not necessarily
无意	wú yì	无	inadvertent; accidental; to have no intention of (doing sth)
无忧无虑	wú yōu wú lǜ	无	carefree and without worries (idiom)
无缘	wú yuán	无	to have no opportunity; no way (of doing sth); no chance
无知	wú zhī	无	ignorant; ignorance
无足轻重	wú zú qīng zhòng	无	insignificant
五花八门	wǔ huā bā mén	二	myriad; all kinds of; all sorts of
五星级	wǔ xīng jí	二	five-star (hotel)
武力	wǔ lì	止	military force
武装	wǔ zhuāng	止	arms; equipment; to arm
侮辱	wǔ rǔ	亻	to insult; to humiliate; dishonor
捂	wǔ	扌	to enclose; to cover with the hand (one's eyes, nose or ears); to cover up (an affair)
舞厅	wǔ tīng	舛	dance hall; ballroom
勿	wù	勹	do not
物流	wù liú	牛	distribution (business); logistics
物体	wù tǐ	牛	object; body; substance
物证	wù zhèng	牛	material evidence
物资	wù zī	牛	goods; supplies
误差	wù chā	讠	difference; error; inaccuracy
误导	wù dǎo	讠	to mislead; to misguide; misleading
误区	wù qū	讠	mistaken ideas; misconceptions; the error of one's ways
雾	wù	雨	fog; mist
务必	wù bì	夂	must; to need to; to be sure to
务实	wù shí	夂	pragmatic; dealing with concrete issues
吸纳	xī nà	口	to take in; to absorb; to admit
吸取	xī qǔ	口	to absorb; to draw (a lesson, insight etc); to assimilate
昔日	xī rì	日	former days; in the past
稀	xī	禾	rare; uncommon; watery
稀罕	xī han	禾	rare; uncommon; rare thing; rarity; to value as a rarity; to cherish
稀奇	xī qí	禾	rare; strange
稀少	xī shǎo	禾	sparse; rare
锡	xī	钅	tin (chemistry); to bestow; to confer
熄火	xī huǒ	火	(of fire, lamp etc) to go out; to put out (fire); (fig.) to die down
熙熙攘攘	xī xī rǎng rǎng	灬	bustling with activity (idiom)
嬉笑	xī xiào	女	to be laughing and playing; to giggle
膝盖	xī gài	⺼	knee; (Internet slang) to kneel down (in admiration)
习俗	xí sú	冫	custom; tradition; local tradition
席	xí	巾	woven mat; seat; banquet
席位	xí wèi	巾	a seat (in a theater, stadium etc); parliamentary or congressional seat
袭击	xí jī	龙	attack (esp. surprise attack); raid; to attack
媳妇	xí fù	女	daughter-in-law; wife (of a younger man); young married woman
洗涤剂	xǐ dí jì	氵	cleaning agent; detergent
洗礼	xǐ lǐ	氵	baptism (lit. or fig.)
喜出望外	xǐ chū wàng wài	口	to be pleased beyond one's expectations (idiom); overjoyed at the turn of events
喜好	xǐ hào	口	to like; fond of; to prefer
喜酒	xǐ jiǔ	口	wedding feast; liquor drunk at a wedding feast
喜怒哀乐	xǐ nù āi lè	口	four types of human emotions, namely: happiness 欢喜, anger 愤怒, sorrow 哀 and joy 快乐
喜庆	xǐ qìng	口	jubilation; festive
喜事	xǐ shì	口	happy occasion; wedding
喜糖	xǐ táng	口	sweet given on a happy occasion (esp. wedding)
喜洋洋	xǐ yáng yáng	口	radiant with joy
喜悦	xǐ yuè	口	happy; joyous
细腻	xì nì	纟	exquisite; meticulous
细微	xì wēi	纟	tiny; minute; fine
细心	xì xīn	纟	careful; attentive
息息相关	xī xī xiāng guān	心	closely bound up (idiom); intimately related
虾	há	虫	used in 虾蟆
瞎	xiā	目	blind; groundlessly; foolishly
侠义	xiá yì	亻	chivalrous; chivalry; knight-errantry
峡谷	xiá gǔ	山	canyon; gill; ravine
狭隘	xiá ài	犭	narrow; tight; narrow minded
狭小	xiá xiǎo	犭	narrow
狭窄	xiá zhǎi	犭	narrow
下场	xià chǎng	一	to leave (the stage, an exam room, the playing field etc); to take part in some activity; to take an examination (in the imperial examination system)
下调	xià diào	一	to demote; to pass down to a lower unit
下跌	xià diē	一	to fall; to tumble
下岗	xià gǎng	一	(of a guard, sentry etc) to come off duty; (of a worker) be to laid off
下功夫	xià gōng fu	一	see 夫
下海	xià hǎi	一	to go out to sea; to enter the sea (to swim etc); (fig.) to take the plunge (e.g. leave a secure job, or enter prostitution etc)
下级	xià jí	一	low ranking; low level; underclass
下决心	xià jué xīn	一	to determine; to resolve
下令	xià lìng	一	to give an order; to command
下落	xià luò	一	whereabouts; to drop; to fall
下期	xià qī	一	next period (week, month or quarter etc)
下棋	xià qí	一	to play chess
下山	xià shān	一	to go down a hill; (of the sun or moon) to set
下手	xià shǒu	一	to start; to put one's hand to; to set about
下属	xià shǔ	一	subordinate; underling
下台	xià tái	一	to go off the stage; to fall from position of prestige; to step down (from office etc)
下乡	xià xiāng	一	to go to the countryside
下旬	xià xún	一	last third of the month
下一代	xià yī dài	一	the next generation
下意识	xià yì shí	一	subconscious mind
下游	xià yóu	一	lower reaches (of a river); lower level; lower echelon
下坠	xià zhuì	一	(of objects) to fall; to drop; to droop
吓唬	xià hu	口	to scare; to frighten
吓人	xià rén	口	to scare; scary; frightening
夏令营	xià lìng yíng	夊	summer camp
先例	xiān lì	儿	antecedent; precedent
先天	xiān tiān	儿	embryonic period (contrasted with 后天 [hòu tiān]); inborn; innate
纤维	xiān wéi	纟	fiber
掀	xiān	扌	to lift (a lid); to rock; to convulse
掀起	xiān qǐ	扌	to lift; to raise (a lid etc); (of a storm) to surge; to stir up (waves etc); (fig.) to trigger; set off (a wave of popularity, a controversy etc)
鲜活	xiān huó	鱼	vivid; lively; (of food ingredients) live or fresh
鲜美	xiān měi	鱼	delicious; tasty
鲜血	xiān xuè	鱼	blood
弦	xián	弓	bow string; string of musical instrument; watchspring
衔接	xián jiē	彳	to link up; to connect; to join
嫌弃	xián qì	女	to regard with disdain; to shun
嫌疑	xián yí	女	suspicion; to have suspicions
显而易见	xiǎn ér yì jiàn	日	clearly and easy to see (idiom); obviously; clearly; it goes without saying
显赫	xiǎn hè	日	illustrious; celebrated
显示器	xiǎn shì qì	日	monitor (computer)
显现	xiǎn xiàn	日	appearance; to appear
显眼	xiǎn yǎn	日	conspicuous; eye-catching; glamorous
现成	xiàn chéng	王	ready-made; readily available
现任	xiàn rèn	王	to occupy a post currently; current (president etc); incumbent
现行	xiàn xíng	王	to be in effect; in force; current
线条	xiàn tiáo	纟	line (in drawing, calligraphy etc); the lines or contours of a three-dimensional object (hairstyle, clothing, car etc)
限	xiàn	阝	to limit; to restrict; (bound form) limit
限定	xiàn dìng	阝	to restrict to; to limit
限度	xiàn dù	阝	limitation; limit
限于	xiàn yú	阝	to be limited to; to be confined to
宪法	xiàn fǎ	宀	constitution (of a country)
陷	xiàn	阝	pitfall; trap; to get stuck
陷阱	xiàn jǐng	阝	pitfall; snare; trap
馅儿	xiàn r	饣	erhua variant of 馅; (of food) filling; stuffing
羡慕	xiàn mù	羊	to envy; to admire
献血	xiàn xuè	犬	to donate blood
腺	xiàn	⺼	gland
仙鹤	xiān hè	亻	red-crowned crane (Grus japonensis)
仙女	xiān nǚ	亻	fairy
乡亲	xiāng qīn	幺	fellow countryman (from the same village); local people; villager
乡下	xiāng xia	幺	countryside; rural area
相伴	xiāng bàn	目	to accompany sb; to accompany each other
相比之下	xiāng bǐ zhī xià	目	by comparison
相差	xiāng chà	目	to differ; discrepancy between
相传	xiāng chuán	目	to pass on; to hand down; tradition has it that ...
相当于	xiāng dāng yú	目	equivalent to
相对	xiāng duì	目	relatively; opposite; to resist
相对而言	xiāng duì ér yán	目	relatively speaking; comparatively speaking
相辅相成	xiāng fǔ xiāng chéng	目	to complement one another (idiom)
相继	xiāng jì	目	in succession; following closely
相连	xiāng lián	目	to link; to join; link
相识	xiāng shí	目	to get to know each other; acquaintance
相提并论	xiāng tí bìng lùn	目	to discuss two disparate things together (idiom); to mention on equal terms; to place on a par with; (often with negatives: impossible to mention X in the same breath as Y)
相通	xiāng tōng	目	interlinked; connected; communicating
相依为命	xiāng yī wéi mìng	目	mutually dependent for life (idiom); to rely upon one another for survival; interdependent
相遇	xiāng yù	目	to meet; to encounter; to come across
相约	xiāng yuē	目	to agree (on a meeting place, date etc); to reach agreement; to make an appointment
香料	xiāng liào	香	spice; flavoring; condiment
香水	xiāng shuǐ	香	perfume; cologne
香味	xiāng wèi	香	fragrance; bouquet; sweet smell
香烟	xiāng yān	香	cigarette; smoke from burning incense
香油	xiāng yóu	香	sesame oil; perfumed oil
镶	xiāng	钅	to inlay; to embed; ridge
镶嵌	xiāng qiàn	钅	to inlay; to embed; to set (e.g. a jewel in a ring)
详尽	xiáng jìn	讠	thorough and detailed; exhaustive; the tedious details in full
祥和	xiáng hé	礻	auspicious and peaceful
享	xiǎng	亠	to enjoy; to benefit; to have the use of
享有	xiǎng yǒu	亠	to enjoy (rights, privileges etc)
响亮	xiǎng liàng	口	loud and clear; resounding
响起	xiǎng qǐ	口	(of a sound) to come forth; (of a sound source) to ring out; to sound
响应	xiǎng yìng	口	to respond to; answer
想方设法	xiǎng fāng shè fǎ	心	to think up every possible method (idiom); to devise ways and means; to try this, that and the other
向来	xiàng lái	口	always (previously)
向往	xiàng wǎng	口	to yearn for; to look forward to
向着	xiàng zhe	口	towards; facing (sb or sth); (coll.) to side with
项链	xiàng liàn	页	necklace
像样	xiàng yàng	亻	presentable; decent; up to par
橡胶	xiàng jiāo	木	rubber; caoutchouc
橡皮	xiàng pí	木	rubber; an eraser
消	xiāo	氵	to diminish; to subside; to consume; to reduce; to idle away (the time)
消沉	xiāo chén	氵	depressed; bad mood; low spirit
消遣	xiāo qiǎn	氵	to while the time away; amusement; pastime
萧条	xiāo tiáo	艹	bleak; desolate; (economics) in a slump; sluggish; depressed
销	xiāo	钅	to melt (metal); to cancel; to annul; to sell
销毁	xiāo huǐ	钅	to destroy (by melting or burning); to obliterate
销量	xiāo liàng	钅	sales volume
潇洒	xiāo sǎ	氵	confident and at ease; free and easy
小丑	xiǎo chǒu	小	clown
小贩	xiǎo fàn	小	peddler; hawker
小看	xiǎo kàn	小	to look down on; to underestimate
小康	xiǎo kāng	小	moderately affluent; well-off; a period of peace and prosperity
小路	xiǎo lù	小	minor road; lane; pathway
小品	xiǎo pǐn	小	short, simple literary or artistic creation; essay; skit
小气	xiǎo qì	小	stingy; miserly; narrow-minded
小区	xiǎo qū	小	neighborhood; district
小曲	xiǎo qǔ	小	popular song; folk tune; ballad
小人	xiǎo rén	小	person of low social status (old); I, me (used to refer humbly to oneself); nasty person
小提琴	xiǎo tí qín	小	fiddle; violin
小溪	xiǎo xī	小	brook; streamlet
小心翼翼	xiǎo xīn yì yì	小	cautious and solemn (idiom); very carefully; prudent; gently and cautiously
小卒	xiǎo zú	小	foot soldier; minor figure; a nobody
孝敬	xiào jìng	子	to show filial respect; to give presents (to one's elders or superiors); to support one's aged parents
孝顺	xiào shùn	子	filial; dutiful; devoted to one's parents (and grandparents etc)
肖像	xiào xiàng	⺼	portrait (painting, photo etc); (in a general sense) representation of a person; likeness
效仿	xiào fǎng	攵	see 仿效
效力	xiào lì	攵	effectiveness; positive effect; to serve (in some capacity)
效益	xiào yì	攵	benefit; effectiveness; efficiency
效应	xiào yìng	攵	effect (scientific phenomenon)
协定	xié dìng	十	agreement; accord; to reach an agreement
协同	xié tóng	十	to cooperate; in coordination with; coordinated
协作	xié zuò	十	cooperation; coordination
邪	xié	阝	old variant of 邪
邪恶	xié è	阝	sinister; vicious; wicked
挟持	xié chí	扌	to seize
携带	xié dài	扌	to carry (on one's person); to support (old); Taiwan pr. [xī dài]
携手	xié shǒu	扌	hand in hand; to join hands; to collaborate
写照	xiě zhào	冖	portrayal
泄	xiè	氵	variant of 泄
泄漏	xiè lòu	氵	(of a liquid or gas) to leak; to divulge; to leak (information)
泄露	xiè lù	氵	to leak (information); to divulge; also pr. [xiè lòu]
泄密	xiè mì	氵	to leak secrets
泄气	xiè qì	氵	to leak (gas); to be discouraged; to despair
泻	xiè	氵	to flow out swiftly; to flood; a torrent
卸	xiè	卩	to unload; to unhitch; to remove or strip
心爱	xīn ài	心	beloved
心安理得	xīn ān lǐ dé	心	to have a clear conscience; to have no qualms about sth
心病	xīn bìng	心	anxiety; sore point; secret worry
心肠	xīn cháng	心	heart; intention; one's inclination
心得	xīn dé	心	what one has learned (through experience, reading etc); knowledge; insight
心慌	xīn huāng	心	to be flustered; (dialect) irregular heart-beat
心急如焚	xīn jí rú fén	心	to burn with impatience; torn with anxiety
心里话	xīn li huà	心	(to express one's) true feelings; what is on one's mind; secret mind
心灵手巧	xīn líng shǒu qiǎo	心	capable; clever; dexterous
心目	xīn mù	心	mind
心声	xīn shēng	心	thoughts; feelings; aspirations
心事	xīn shì	心	a load on one's mind; worry
心思	xīn si	心	mind; thoughts; inclination
心酸	xīn suān	心	to feel sad
心想事成	xīn xiǎng shì chéng	心	to have one's wishes come true; wish you the best!
心胸	xīn xiōng	心	heart; mind; ambition
心血	xīn xuè	心	heart's blood; expenditure (for some project); meticulous care
心眼儿	xīn yǎn r	心	one's thoughts; mind; intention
心意	xīn yì	心	intention; regard; kindly feelings
芯片	xīn piàn	艹	computer chip; microchip
辛勤	xīn qín	辛	hardworking; industrious
辛酸	xīn suān	辛	pungent (taste); bitter; fig. sad
欣慰	xīn wèi	欠	to be gratified
欣喜	xīn xǐ	欠	happy
欣欣向荣	xīn xīn xiàng róng	欠	(idiom) flourishing; thriving
新潮	xīn cháo	斤	modern; fashionable
新陈代谢	xīn chén dài xiè	斤	metabolism (biology); the new replaces the old (idiom)
新房	xīn fáng	斤	brand new house; bridal chamber
新款	xīn kuǎn	斤	new style; latest fashion; new model
新奇	xīn qí	斤	novel; new; exotic
新生	xīn shēng	斤	new; newborn; emerging
新式	xīn shì	斤	new style; latest type
新手	xīn shǒu	斤	new hand; novice; raw recruit
新颖	xīn yǐng	斤	lit. new bud; fig. new and original
信贷	xìn dài	亻	credit; borrowed money
信件	xìn jiàn	亻	letter (sent by mail)
信赖	xìn lài	亻	to trust; to have confidence in; to have faith in
信誉	xìn yù	亻	prestige; distinction; reputation
星座	xīng zuò	日	constellation; astrological sign
猩猩	xīng xing	犭	orangutan; (slang) dialect speaker whose speech is corrupted by Standard Mandarin
腥	xīng	⺼	fishy (smell)
刑法	xíng fǎ	刂	criminal law
行家	háng jiā	行	connoisseur; expert; veteran
行列	háng liè	行	formation; array; (fig.) ranks (as in "join the ranks of ...")
行情	háng qíng	行	market price; quotation of market price; the current market situation
行使	xíng shǐ	行	to exercise (a right etc)
行政	xíng zhèng	行	administration; (attributive) administrative; executive
行走	xíng zǒu	行	to walk
形形色色	xíng xíng sè sè	彡	all kinds of; all sorts of; every (different) kind of
形影不离	xíng yǐng bù lí	彡	inseparable (as form and shadow)
醒来	xǐng lái	酉	to waken
醒目	xǐng mù	酉	eye-grabbing (headline); striking (illustration)
醒悟	xǐng wù	酉	to come to oneself; to come to realize; to come to see the truth
兴奋剂	xīng fèn jì	八	stimulant; doping (in athletics)
兴高采烈	xìng gāo cǎi liè	八	happy and excited (idiom); in high spirits; in great delight
兴建	xīng jiàn	八	to build; to construct
兴起	xīng qǐ	八	to rise; to spring up; to burgeon
兴致	xìng zhì	八	mood; spirits; interest
姓氏	xìng shì	女	family name
幸存	xìng cún	干	to survive (a disaster)
幸好	xìng hǎo	干	fortunately
幸亏	xìng kuī	干	fortunately; luckily
幸免	xìng miǎn	干	to avoid (an unpleasant fate)
性价比	xìng jià bǐ	忄	cost-performance ratio
性命	xìng mìng	忄	life
性情	xìng qíng	忄	nature; temperament
凶残	xiōng cán	凵	savage; cruel; fierce
凶恶	xiōng è	凵	fierce; ferocious; fiendish
凶狠	xiōng hěn	凵	variant of 狠
凶猛	xiōng měng	凵	fierce; violent; ferocious
汹涌	xiōng yǒng	氵	to surge up violently (of ocean, river, lake etc); turbulent
胸膛	xiōng táng	⺼	chest
胸有成竹	xiōng yǒu chéng zhú	⺼	(idiom) to have a well thought out plan in mind
雄厚	xióng hòu	隹	substantial; robust; ample; abundant
休克	xiū kè	亻	shock (loanword); to go into shock
休眠	xiū mián	亻	to be dormant (biology); inactive (volcano); to hibernate (computing)
休想	xiū xiǎng	亻	don't think (that); don't imagine (that)
休养	xiū yǎng	亻	to recuperate; to recover; to convalesce
修补	xiū bǔ	亻	to mend
修订	xiū dìng	亻	to revise
修路	xiū lù	亻	to repair a road
修长	xiū cháng	亻	slender; lanky; tall and thin
修正	xiū zhèng	亻	to revise; to amend
羞愧	xiū kuì	羊	ashamed
秀丽	xiù lì	禾	pretty; beautiful
秀美	xiù měi	禾	elegant; graceful
绣	xiù	纟	variant of 绣
袖手旁观	xiù shǒu páng guān	衤	to watch with folded arms (idiom); to look on without lifting a finger
锈	xiù	钅	variant of 锈
嗅觉	xiù jué	口	sense of smell
须	xū	彡	must; to have to; to wait
虚	xū	虍	emptiness; void; abstract theory or guiding principles
虚构	xū gòu	虍	to make up; fabrication; fictional
虚幻	xū huàn	虍	imaginary; illusory
虚假	xū jiǎ	虍	false; phony; pretense
虚拟	xū nǐ	虍	to imagine; to make up; fictitious; theoretical; hypothetical; (computing) to emulate
虚弱	xū ruò	虍	weak; in poor health
虚伪	xū wěi	虍	false; hypocritical; artificial
需	xū	雨	to require; to need; to want
徐徐	xú xú	彳	slowly; gently
许	xǔ	讠	to allow; to permit; to promise
许可证	xǔ kě zhèng	讠	license; authorization; permit
旭日	xù rì	日	the rising sun
序	xù	广	(bound form) order; sequence; (bound form) introductory; initial; preface
序幕	xù mù	广	prologue
叙述	xù shù	又	to relate (a story or information); to tell or talk about; to recount
续	xù	纟	to continue; to replenish
酗酒	xù jiǔ	酉	heavy drinking; to get drunk; to drink to excess
絮叨	xù dao	糸	long-winded; garrulous; to talk endlessly without getting to the point
宣称	xuān chēng	宀	to assert; to claim
宣读	xuān dú	宀	to read out loud to an audience; a prepared speech (e.g. to a party conference)
宣告	xuān gào	宀	to declare; to proclaim
宣誓	xuān shì	宀	to swear an oath (of office); to make a vow
宣泄	xuān xiè	宀	to drain (by leading off water); to unburden oneself; to divulge
宣言	xuān yán	宀	declaration; manifesto
宣扬	xuān yáng	宀	to publicize; to advertise; to spread far and wide
喧哗	xuān huá	口	hubbub; clamor; to make a racket
喧闹	xuān nào	口	to make a noise; noisy
玄	xuán	玄	black; mysterious
玄机	xuán jī	玄	profound theory (in Daoism and Buddhism); mysterious principles
悬挂	xuán guà	心	to suspend; to hang; (vehicle) suspension
悬念	xuán niàn	心	suspense in a movie, play etc; concern for sb's welfare
悬殊	xuán shū	心	widely different; large disparity
悬崖	xuán yá	心	precipice; overhanging cliff
旋律	xuán lǜ	方	melody
旋涡	xuán wō	方	spiral; whirlpool; eddy
选民	xuǎn mín	辶	voter; constituency; electorate
选项	xuǎn xiàng	辶	option; alternative; choice; to choose a project
选用	xuǎn yòng	辶	to choose for some purpose; to select and use
炫耀	xuàn yào	火	dazzling; to show off; to flaunt
削	xiāo	刂	to peel with a knife; to pare; to cut (a ball at tennis etc)
削弱	xuē ruò	刂	to weaken; to impair; to cripple
靴子	xuē zi	革	boots
穴位	xué wèi	穴	acupuncture point; location of a grave
学历	xué lì	子	educational background; academic qualifications
学士	xué shì	子	bachelor's degree; person holding a university degree
学说	xué shuō	子	theory; doctrine
学堂	xué táng	子	college; school (old)
学业	xué yè	子	studies; schoolwork
学艺	xué yì	子	to learn a skill or art
学子	xué zǐ	子	(literary) student; scholar
雪山	xuě shān	雨	snow-capped mountain
雪上加霜	xuě shàng jiā shuāng	雨	(idiom) to make matters even worse; to add insult to injury
血脉	xuè mài	血	blood vessels
血栓	xuè shuān	血	blood clot; thrombus
血压	xuè yā	血	blood pressure
血缘	xuè yuán	血	bloodline
勋章	xūn zhāng	力	medal; decoration
熏	xūn	灬	to smoke; to fumigate; to assail the nostrils
熏陶	xūn táo	灬	to seep in; to influence; to nurture
寻	xún	彐	to search; to look for; to seek
寻常	xún cháng	彐	usual; common; ordinary
寻觅	xún mì	彐	to look for
巡逻	xún luó	巛	to patrol (police, army or navy)
驯	xùn	马	to attain gradually; to tame; Taiwan pr. [xún]
循序渐进	xún xù jiàn jìn	彳	in sequence, step by step (idiom); to make steady progress incrementally
逊色	xùn sè	辶	inferior (often in the combination 毫无逊色, not in the least inferior)
训	xùn	讠	to teach; to train; to admonish
丫头	yā tou	丨	girl; servant girl; (used deprecatingly, but sometimes also as a term of endearment)
压倒	yā dǎo	厂	to overwhelm; to overpower; overwhelming
压缩	yā suō	厂	to compress; compression
压抑	yā yì	厂	to constrain or repress emotions; oppressive; stifling
压制	yā zhì	厂	to suppress; to inhibit; to stifle
押	yā	扌	to mortgage; to pawn; to detain in custody
鸦雀无声	yā què wú shēng	鸟	lit. crow and peacock make no sound; absolute silence (idiom); not a single voice can be heard; absolute silence
牙齿	yá chǐ	牙	tooth; dental
牙膏	yá gāo	牙	toothpaste
芽	yá	艹	bud; sprout
哑	yā	口	(onom.) sound of cawing; sound of infant learning to talk; variant of 呀
烟囱	yān cōng	火	chimney
烟火	yān huǒ	火	smoke and fire; fireworks
淹	yān	氵	to flood; to submerge; to drown
延	yán	廴	to prolong; to extend; to delay
延缓	yán huǎn	廴	to defer; to postpone; to put off
延误	yán wu	廴	to delay; to be held up; to miss (an opportunity)
严谨	yán jǐn	一	rigorous; strict; careful; (of writing) well organized; meticulous
严禁	yán jìn	一	to strictly prohibit
严峻	yán jùn	一	grim; severe; rigorous
严密	yán mì	一	strict; tight (organization, surveillance etc)
言辞	yán cí	言	words; expression; what one says
言论	yán lùn	言	expression of opinion; views; remarks
言行	yán xíng	言	words and actions; what one says and what one does
岩石	yán shí	山	rock
沿岸	yán àn	氵	coastal area; littoral or riparian
沿途	yán tú	氵	along the sides of the road; by the wayside
沿线	yán xiàn	氵	along the line (e.g. railway); the region near the line
炎热	yán rè	火	blistering hot; sizzling hot (weather)
炎症	yán zhèng	火	inflammation
研讨	yán tǎo	石	discussion
阎王	Yán wáng	门	(Buddhism) Yama, the King of Hell; (fig.) cruel and tyrannical person
衍生	yǎn shēng	行	to give rise to; to derive; derivative
掩盖	yǎn gài	扌	to conceal; to hide behind; to cover up
掩护	yǎn hù	扌	to screen; to shield; to cover
掩饰	yǎn shì	扌	to cover up; to conceal; to mask
眼红	yǎn hóng	目	to covet; envious; jealous
眼界	yǎn jiè	目	ken; scope
眼色	yǎn sè	目	signal made with one's eyes; meaningful glance
眼神	yǎn shén	目	expression or emotion showing in one's eyes; meaningful glance; wink
眼下	yǎn xià	目	now; at present; subocular (medicine)
演变	yǎn biàn	氵	to develop; to evolve; development
演播室	yǎn bō shì	氵	broadcasting studio
演技	yǎn jì	氵	acting; performing skills
演练	yǎn liàn	氵	to do a drill; to practice; training
演示	yǎn shì	氵	to demonstrate; to show; presentation
演说	yǎn shuō	氵	speech; to deliver a speech
演习	yǎn xí	氵	maneuver; exercise; practice
演戏	yǎn xì	氵	to put on a play; to perform; fig. to pretend
演艺圈	yǎn yì quān	氵	show business
演绎	yǎn yì	氵	(of a story etc) to unfold; to play out; to develop (a technique etc)
厌烦	yàn fán	厂	bored; fed up with sth; sick of sth
厌倦	yàn juàn	厂	to be weary of; to be fed up with; to be bored with
咽	yān	口	throat; pharynx; narrow pass
咽喉	yān hóu	口	throat
艳丽	yàn lì	色	gorgeous; garish and beautiful
验	yàn	马	variant of 验
验收	yàn shōu	马	to inspect and accept; acceptance
验证	yàn zhèng	马	to inspect and verify; experimental verification; to validate (a theory)
焰火	yàn huǒ	火	fireworks
燕子	yàn zi	灬	swallow
秧歌	yāng ge	禾	Yangge, a popular rural folk dance
扬	yáng	扌	to raise; to hoist; the action of tossing or winnowing
阳性	yáng xìng	阝	positive; masculine
杨树	yáng shù	木	poplar tree; various trees of genus Populus
洋溢	yáng yì	氵	brimming with; steeped in
养活	yǎng huo	丷	to provide for; to keep (animals, a family etc); to raise animals
养老金	yǎng lǎo jīn	丷	pension
养老院	yǎng lǎo yuàn	丷	nursing home
养生	yǎng shēng	丷	to maintain good health; to raise a child or animal; curing (of concrete etc)
养殖	yǎng zhí	丷	to cultivate; cultivation; to further
氧	yǎng	气	oxygen (chemistry)
痒	yǎng	疒	variant of 痒; to itch; to tickle
样本	yàng běn	木	sample; specimen
样品	yàng pǐn	木	sample; specimen
妖怪	yāo guài	女	monster; devil
邀	yāo	辶	to invite; to request; to intercept
窑	yáo	穴	kiln; oven; coal pit
谣言	yáo yán	讠	rumor
摇摆	yáo bǎi	扌	to sway; to wobble; to waver
摇滚	yáo gǔn	扌	rock 'n' roll (music); to rock; to fall off
摇晃	yáo huàng	扌	to rock; to shake; to sway
摇篮	yáo lán	扌	cradle
摇摇欲坠	yáo yáo yù zhuì	扌	tottering; on the verge of collapse
遥控	yáo kòng	辶	to direct operations from a remote location; to remotely control
遥远	yáo yuǎn	辶	distant; remote
药材	yào cái	艹	medicinal ingredient
药方	yào fāng	艹	prescription
要不	yào bù	覀	otherwise; or else; how about...?
要不是	yào bu shì	覀	if it were not for; but for
要点	yào diǎn	覀	main point; essential
要害	yào hài	覀	vital part; (fig.) key point; crucial
要紧	yào jǐn	覀	important; urgent
要领	yào lǐng	覀	main aspects; essentials; gist
要命	yào mìng	覀	to cause sb's death; extremely; terribly; (used in complaining about sth) to be a nuisance
要强	yào qiáng	覀	eager to excel; eager to get ahead in life; strong-minded
钥匙	yào shi	钅	key
耀眼	yào yǎn	羽	to dazzle; dazzling
椰子	yē zi	木	a coconut palm; a coconut
也就是说	yě jiù shì shuō	乚	in other words; that is to say; so
野餐	yě cān	里	picnic; to have a picnic
野炊	yě chuī	里	to cook a meal over a campfire (usu. for a group of people on an outing); cookout
野蛮	yě mán	里	barbarous; uncivilized
野兽	yě shòu	里	beast; wild animal
野外	yě wài	里	countryside; areas outside the city
野心	yě xīn	里	ambition; wild schemes; careerism
野营	yě yíng	里	to camp; field lodgings
业	yè	一	line of business; industry; occupation
业绩	yè jì	一	achievement; accomplishment; (in more recent usage) performance (of a business, employee etc)
夜班	yè bān	夕	night shift
夜市	yè shì	夕	night market
夜晚	yè wǎn	夕	night
夜校	yè xiào	夕	evening school; night school
夜以继日	yè yǐ jì rì	夕	night and day (idiom); continuous strenuous effort
夜总会	yè zǒng huì	夕	nightclub; nightspot
液晶	yè jīng	氵	liquid crystal
液体	yè tǐ	氵	liquid
一把手	yī bǎ shǒu	一	working hand; member of a work team; participant; the boss (short form of 手)
一不小心	yī bù xiǎo xīn	一	to be a little bit careless; to have a moment of inattentiveness
一成不变	yī chéng bù biàn	一	(idiom) immutable; impervious to change; set in stone
一筹莫展	yī chóu mò zhǎn	一	to be unable to find a solution; to be at wits' end
一大早	yī dà zǎo	一	at dawn; at first light; first thing in the morning
一动不动	yī dòng bù dòng	一	motionless
一度	yī dù	一	for a time; at one time; one time
一帆风顺	yī fān fēng shùn	一	propitious wind throughout the journey (idiom); plain sailing; to go smoothly
一概	yī gài	一	all; without any exceptions; categorically
一概而论	yī gài ér lùn	一	to lump different matters together (idiom)
一干二净	yī gān èr jìng	一	thoroughly (idiom); completely; one and all
一个劲儿	yī gè jìn r	一	erhua variant of 一个劲; continuously
一鼓作气	yī gǔ zuò qì	一	in a spurt of energy
一锅粥	yī guō zhōu	一	(lit.) a pot of porridge; (fig.) a complete mess
一晃	yī huǎng	一	(of passing time) in an instant; (of a sight) in a flash
一回事	yī huí shì	一	one and the same (thing); one thing (as distinct from another)
一技之长	yī jì zhī cháng	一	proficiency in a particular field (idiom); skill in a specialized area (idiom)
一家人	yī jiā rén	一	household; the whole family
一经	yī jīng	一	as soon as; once (an action has been completed)
一举	yī jǔ	一	a move; an action; in one move
一举一动	yī jǔ yī dòng	一	every movement; each and every move
一卡通	Yī kǎ tōng	一	the name of various contactless smart cards, notably Yikatong (mainly for public transport in Beijing) and iPASS (mainly for public transport in Taiwan)
一揽子	yī lǎn zi	一	all-inclusive; undiscriminating
一连	yī lián	一	in a row; in succession; running
一连串	yī lián chuàn	一	a succession of; a series of
一毛不拔	yī máo bù bá	一	stingy (idiom)
一面	yī miàn	一	one side; one aspect; simultaneously... (and...)
一目了然	yī mù liǎo rán	一	obvious at a glance (idiom)
一年到头	yī nián dào tóu	一	all year round
一旁	yī páng	一	aside; to the side of
一如既往	yī rú jì wǎng	一	just as in the past (idiom); as before; continuing as always
一刹那	yī chà nà	一	a moment; an instant; in a flash
一声不吭	yī shēng bù kēng	一	to not say a word
一事无成	yī shì wú chéng	一	to have achieved nothing; to be a total failure; to get nowhere
一手	yī shǒu	一	a skill; mastery of a trade; by oneself
一瞬间	yī shùn jiān	一	split second
一塌糊涂	yī tā hú tu	一	muddled and completely collapsing (idiom); in an awful condition; complete shambles; a total mess
一体	yī tǐ	一	an integral whole; all concerned; everybody
一天到晚	yī tiān dào wǎn	一	all day long; the whole day
一头	yī tóu	一	one head; a head full of sth; one end (of a stick)
一味	yī wèi	一	blindly; invariably
一无所有	yī wú suǒ yǒu	一	not having anything at all (idiom); utterly lacking; without two sticks to rub together
一无所知	yī wú suǒ zhī	一	not knowing anything at all (idiom); completely ignorant; without an inkling
一系列	yī xì liè	一	a series of; a string of
一线	yī xiàn	一	front line
一心	yī xīn	一	wholeheartedly; heart and soul
一心一意	yī xīn yī yì	一	concentrating one's thoughts and efforts; single-minded; bent on
一言不发	yī yán bù fā	一	to not say a word (idiom)
一言一行	yī yán yī xíng	一	every word and action (idiom)
一眼	yī yǎn	一	a glance; a quick look; a glimpse
一一	yī yī	一	one by one; one after another
一应俱全	yī yīng jù quán	一	with everything needed available
一早	yī zǎo	一	early in the morning; at dawn
一长一短	yī cháng yī duǎn	一	talking endlessly; long-winded
一阵	yī zhèn	一	a burst; a fit; a peal
伊斯兰教	Yī sī lán jiào	亻	Islam
衣食住行	yī shí zhù xíng	衣	clothing, food, housing and transport (idiom); people's basic needs
医务	yī wù	匸	medical affairs
依	yī	亻	to depend on; to comply with or listen to sb; according to
依托	yī tuō	亻	to rely on; to depend on; support
依依不舍	yī yī bù shě	亻	reluctant to part (idiom); broken-hearted at having to leave
仪表	yí biǎo	亻	appearance; bearing; meter (i.e. measuring instrument)
怡然自得	yí rán zì dé	忄	happy and content (idiom)
姨	yí	女	mother's sister; aunt
移交	yí jiāo	禾	to transfer; to hand over
移植	yí zhí	禾	to transplant
遗留	yí liú	辶	to leave behind; to hand down
遗弃	yí qì	辶	to leave; to abandon
遗体	yí tǐ	辶	remains (of a dead person)
遗忘	yí wàng	辶	to forget; to cease to think about (sb or sth) anymore
遗物	yí wù	辶	remnant
遗愿	yí yuàn	辶	final wishes of the departed
遗址	yí zhǐ	辶	ruins; historic relics
遗嘱	yí zhǔ	辶	testament; will
疑点	yí diǎn	疋	a doubtful point
疑惑	yí huò	疋	to doubt; to distrust; unconvincing
疑虑	yí lǜ	疋	hesitation; misgivings; doubt
以	yǐ	人	old variant of 以
以免	yǐ miǎn	人	in order to avoid; so as not to
以身作则	yǐ shēn zuò zé	人	to set an example (idiom); to serve as a model
以至于	yǐ zhì yú	人	down to; up to; to the extent that...
以致	yǐ zhì	人	to such an extent as to; down to; up to
矣	yǐ	矢	classical final particle, similar to modern 了
倚	yǐ	亻	to lean on; to rely upon
义工	yì gōng	丿	volunteer worker; volunteer work
议	yì	讠	to comment on; to discuss; to suggest
议程	yì chéng	讠	agenda; agenda item
议会	yì huì	讠	parliament; legislative assembly
议员	yì yuán	讠	member (of a legislative body); representative
亦	yì	亠	also
屹立	yì lì	山	to tower; to stand straight (of person's bearing)
异口同声	yì kǒu tóng shēng	廾	different mouths, same voice; to speak in unison (idiom)
异想天开	yì xiǎng tiān kāi	廾	to imagine the wildest thing; to indulge in fantasy
异性	yì xìng	廾	the opposite sex; of the opposite sex; heterosexual
异议	yì yì	廾	objection; dissent
抑扬顿挫	yì yáng dùn cuò	扌	see 顿挫抑扬
抑郁	yì yù	扌	depressed; despondent; gloomy
抑郁症	yì yù zhèng	扌	clinical depression
抑制	yì zhì	扌	to inhibit; to keep down; to suppress
译	yì	讠	to translate; to interpret
易拉罐	yì lā guàn	日	pull-top can; easy-open can (with ring-pull)
疫苗	yì miáo	疒	vaccine
益处	yì chu	皿	benefit
意料	yì liào	心	to anticipate; to expect; expectations
意料之外	yì liào zhī wài	心	(idiom) contrary to expectation; unexpected
意图	yì tú	心	intent; intention; to intend
意向	yì xiàng	心	intention; purpose; intent
溢	yì	氵	to overflow; (literary) excessive; old variant of 镒
毅力	yì lì	殳	perseverance; willpower
毅然	yì rán	殳	firmly; resolutely; without hesitation
因人而异	yīn rén ér yì	囗	varying from person to person (idiom); different for each individual
阴暗	yīn àn	阝	dim; dark; overcast
阴性	yīn xìng	阝	negative; feminine
音响	yīn xiǎng	音	sound; acoustics; audio
殷勤	yīn qín	殳	politely; solicitously; eagerly attentive
银幕	yín mù	钅	movie screen
引发	yǐn fā	弓	to lead to; to trigger; to initiate
引经据典	yǐn jīng jù diǎn	弓	lit. to quote the classics; to quote chapter and verse (idiom)
引领	yǐn lǐng	弓	to crane one's neck; to await eagerly; to lead
引擎	yǐn qíng	弓	engine (loanword)
引人入胜	yǐn rén rù shèng	弓	to enchant; fascinating
引人注目	yǐn rén zhù mù	弓	to attract attention; eye-catching; conspicuous
引入	yǐn rù	弓	to draw into; to pull into; to introduce
引用	yǐn yòng	弓	to quote; to cite; to recommend
引诱	yǐn yòu	弓	to coerce (sb into doing sth bad); to lure (into a trap); to seduce
饮水	yǐn shuǐ	饣	drinking water
饮用水	yǐn yòng shuǐ	饣	drinking water; potable water
隐蔽	yǐn bì	阝	to conceal; to hide; covert
隐患	yǐn huàn	阝	a danger concealed within sth; hidden damage; misfortune not visible from the surface
隐瞒	yǐn mán	阝	to conceal; to hide (a taboo subject); to cover up the truth
隐情	yǐn qíng	阝	sth one wishes to keep secret; ulterior motive; a subject best avoided
隐身	yǐn shēn	阝	to hide oneself; invisible (person or online status)
隐形	yǐn xíng	阝	invisible
隐性	yǐn xìng	阝	hidden; crypto-; recessive (gene)
隐约	yǐn yuē	阝	vague; faint; indistinct
瘾	yǐn	疒	addiction; craving
印刷术	yìn shuā shù	卩	printing; printing technology
印章	yìn zhāng	卩	seal; signet; chop
印证	yìn zhèng	卩	to confirm; to corroborate; to verify; proof; evidence
应酬	yìng chou	广	to engage in social activities; to socialize; dinner party; banquet; social engagement
应付	yìng fu	广	to deal with; to cope
应聘	yìng pìn	广	to accept a job offer; to apply for an advertised position
应邀	yìng yāo	广	at sb's invitation; on invitation
应有尽有	yīng yǒu jìn yǒu	广	everything that should be here is here (idiom); all one can think of is on hand; to have all one needs
英镑	Yīng bàng	艹	pound sterling
英俊	yīng jùn	艹	handsome
婴儿	yīng ér	女	infant; baby; lead (Pb)
鹰	yīng	鸟	eagle; falcon; hawk
迎	yíng	辶	to welcome; to meet; to forge ahead (esp. in the face of difficulties); to meet face to face
迎合	yíng hé	辶	to cater to; to pander to
盈利	yíng lì	皿	profit; gain; to make profits
荧光	yíng guāng	艹	fluorescence; fluorescent
营救	yíng jiù	艹	to rescue
营造	yíng zào	艹	to build (housing); to construct; to make
赢家	yíng jiā	贝	winner
影像	yǐng xiàng	彡	image
映	yìng	日	to reflect (light); to shine; to project (an image onto a screen etc)
硬币	yìng bì	石	coin
硬朗	yìng lǎng	石	robust; healthy
硬盘	yìng pán	石	hard disk
拥护	yōng hù	扌	to endorse; to support
拥挤	yōng jǐ	扌	crowded; to throng; congestion
庸俗	yōng sú	广	vulgar; tacky; tawdry
永不	yǒng bù	水	never; will never
永恒	yǒng héng	水	eternal; everlasting; fig. to pass into eternity (i.e. to die)
永久	yǒng jiǔ	水	everlasting; perpetual; lasting
勇往直前	yǒng wǎng zhí qián	力	to advance bravely
勇于	yǒng yú	力	to dare to; to be brave enough to
涌	chōng	氵	(used in place names)
涌入	yǒng rù	氵	to come pouring in; influx
涌现	yǒng xiàn	氵	to emerge in large numbers; to spring up; to emerge prominently
踊跃	yǒng yuè	足	to leap; to jump; eager
用餐	yòng cān	用	to eat a meal
用功	yòng gōng	用	diligent; industrious (in one's studies); to study hard
用力	yòng lì	用	to exert oneself physically
用人	yòng rén	用	servant; to employ sb for a job; to manage people
用意	yòng yì	用	intention; purpose
优	yōu	亻	excellent; superior
优化	yōu huà	亻	to optimize
优雅	yōu yǎ	亻	grace; graceful
优异	yōu yì	亻	exceptional; outstandingly good
优越	yōu yuè	亻	superior; superiority
忧愁	yōu chóu	忄	to be worried
忧虑	yōu lǜ	忄	to worry; anxiety (about)
忧郁	yōu yù	忄	sullen; depressed; melancholy; dejected
悠久	yōu jiǔ	心	long (tradition, history etc)
悠闲	yōu xián	心	variant of 悠闲; leisurely
尤为	yóu wéi	尢	especially
由此看来	yóu cǐ kàn lái	田	thereby; judging from this
由此可见	yóu cǐ kě jiàn	田	from this, it can be seen that...
由来	yóu lái	田	origin
由衷	yóu zhōng	田	heartfelt; sincere; unfeigned
犹如	yóu rú	犭	similar to; like
犹豫不决	yóu yù bù jué	犭	hesitancy; indecision; to waver
邮编	yóu biān	阝	postal code; zip code
邮政	yóu zhèng	阝	postal service; postal
油画	yóu huà	氵	oil painting
游船	yóu chuán	氵	pleasure boat; cruise ship
游览	yóu lǎn	氵	to go sightseeing; to tour; to visit
有朝一日	yǒu zhāo yī rì	月	one day; sometime in the future
有待	yǒu dài	月	not yet (done); pending
有的放矢	yǒu dì fàng shǐ	月	lit. to have a target in mind when shooting one's arrows (idiom); fig. to have a clear objective
有机	yǒu jī	月	organic
有口无心	yǒu kǒu wú xīn	月	to speak harshly but without any bad intent (idiom)
有两下子	yǒu liǎng xià zi	月	to have real skill; to know one's stuff
有声有色	yǒu shēng yǒu sè	月	having sound and color (idiom); vivid; dazzling
有所	yǒu suǒ	月	somewhat; to some extent
有所不同	yǒu suǒ bù tóng	月	to differ to some extent (idiom)
有望	yǒu wàng	月	hopeful; promising
有效期	yǒu xiào qī	月	period of validity; sell-by date
有幸	yǒu xìng	月	fortunately
有序	yǒu xù	月	regular; orderly; successive
有益	yǒu yì	月	useful; beneficial; profitable
有意	yǒu yì	月	to intend; intentionally; interested in
有助于	yǒu zhù yú	月	to contribute to; to promote
幼稚	yòu zhì	幺	young; childish; puerile
诱饵	yòu ěr	讠	bait
诱发	yòu fā	讠	to induce; to cause; to elicit
诱惑	yòu huò	讠	to entice; to lure; to induce
诱人	yòu rén	讠	attractive; alluring; captivating
友情	yǒu qíng	又	friendly feelings; friendship
友人	yǒu rén	又	friend
友善	yǒu shàn	又	friendly
余	yú	人	(literary) I; me; variant of 余
余地	yú dì	人	margin; leeway
余额	yú é	人	balance (of an account, bill etc); surplus; remainder
渔船	yú chuán	氵	fishing boat
渔民	yú mín	氵	fisherman; fisher folk
逾期	yú qī	辶	to be overdue; to fail to meet a deadline; to be behind in doing sth
愚蠢	yú chǔn	心	silly; stupid
愚公移山	yú gōng yí shān	心	the old man moves mountains (idiom); fig. where there's a will, there's a way
舆论	yú lùn	车	public opinion
与此同时	yǔ cǐ tóng shí	一	at the same time; meanwhile
与否	yǔ fǒu	一	whether or not (at the end of a phrase)
与其	yǔ qí	一	rather than...; 与其 A 如 B (rather than A, better to B)
与日俱增	yǔ rì jù zēng	一	to increase steadily; to grow with each passing day
与时俱进	yǔ shí jù jìn	一	abreast of modern developments; to keep up with the times; progressive
与众不同	yǔ zhòng bù tóng	一	to stand out from the masses (idiom)
予以	yǔ yǐ	亅	to give; to impose; to apply
宇宙	yǔ zhòu	宀	universe; cosmos
语气	yǔ qì	讠	tone; manner of speaking; mood
浴室	yù shì	氵	bathroom (room used for bathing)
预定	yù dìng	页	to schedule in advance
预感	yù gǎn	页	to have a premonition; premonition
预告	yù gào	页	to forecast; to predict; advance notice
预见	yù jiàn	页	to foresee; to predict; to forecast
预料	yù liào	页	to forecast; to anticipate; expectation
预赛	yù sài	页	preliminary competition; to hold preliminary heats
预示	yù shì	页	to indicate; to foretell; to forebode
预售	yù shòu	页	to sell in advance
预算	yù suàn	页	budget
预先	yù xiān	页	beforehand; in advance
预言	yù yán	页	to predict; prophecy
预兆	yù zhào	页	omen; sign (of sth yet to occur); prior indication
欲望	yù wàng	欠	desire; longing; appetite; craving
寓言	yù yán	宀	fable
寓意	yù yì	宀	moral (of a story); lesson to be learned; implication
遇难	yù nàn	辶	to perish; to be killed
遇上	yù shàng	辶	to come across (sb); to run into
遇险	yù xiǎn	辶	to get into difficulties; to meet with danger
愈合	yù hé	心	(of a wound) to heal
愈来愈	yù lái yù	心	more and more
愈演愈烈	yù yǎn yù liè	心	ever more critical; problems get more and more intense
冤	yuān	冖	injustice; grievance; wrong
冤枉	yuān wang	冖	to accuse wrongly; to treat unjustly; injustice
渊源	yuān yuán	氵	origin; source; relationship
元老	yuán lǎo	儿	senior figure; elder; doyen
元首	yuán shǒu	儿	head of state
元宵节	Yuán xiāo jié	儿	Lantern Festival, the final event of the Spring Festival 春节, on 15th of first month of the lunar calendar
原本	yuán běn	厂	originally; original
原材料	yuán cái liào	厂	raw and semifinished materials
原创	yuán chuàng	厂	to create (sth original); (adj.) original; originality
原地	yuán dì	厂	(in) the original place; the place where one currently is; place of origin
原型	yuán xíng	厂	model; prototype; archetype
原汁原味	yuán zhī yuán wèi	厂	original; authentic
原装	yuán zhuāng	厂	genuine; intact in original packaging (not locally assembled and packaged)
圆形	yuán xíng	囗	round; circular
缘分	yuán fèn	纟	fate or chance that brings people together; predestined affinity or relationship; (Budd.) destiny
源泉	yuán quán	氵	fountainhead; well-spring; water source
源头	yuán tóu	氵	source; fountainhead
源于	yuán yú	氵	has its origins in
源源不断	yuán yuán bù duàn	氵	a steady flow (idiom); an unending stream
远程	yuǎn chéng	辶	remote; long distance; long range
远见	yuǎn jiàn	辶	foresight; discernment; vision
远近闻名	yuǎn jìn wén míng	辶	to be known far and wide; to be well-known
怨恨	yuàn hèn	心	to resent; to harbor a grudge against; to loathe
怨气	yuàn qì	心	grievance; resentment; complaint
怨言	yuàn yán	心	complaint
院士	yuàn shì	阝	scholar; academician; fellow (of an academy)
曰	yuē	曰	to speak; to say
约定俗成	yuē dìng sú chéng	纟	established by popular usage (idiom); common usage agreement; customary convention
月初	yuè chū	月	start of month; early in the month
月票	yuè piào	月	monthly ticket
岳父	yuè fù	山	wife's father, father-in-law
岳母	yuè mǔ	山	wife's mother, mother-in-law
悦耳	yuè ěr	忄	sweet-sounding; beautiful (of sound)
阅历	yuè lì	门	to experience; experience
越发	yuè fā	走	increasingly; more and more; ever more
越过	yuè guò	走	to cross over; to transcend; to cover distance
晕倒	yūn dǎo	日	to faint; to swoon; to black out
陨石	yǔn shí	阝	meteorite; aerolite
孕妇	yùn fù	子	pregnant woman
孕育	yùn yù	子	to be pregnant; to produce offspring; to nurture (a development, school of thought, artwork etc)
运河	yùn hé	辶	canal
运送	yùn sòng	辶	to transport; to carry
运营	yùn yíng	辶	to be in operation; to do business; (of train, bus etc) to be in service
运转	yùn zhuǎn	辶	to work; to operate; to revolve
酝酿	yùn niàng	酉	(of alcohol) to ferment; (of a crisis) to be brewing; to mull over (an issue)
韵味	yùn wèi	音	implicit charm in rhyme or sound; hinted appeal; interest
蕴藏	yùn cáng	艹	to hold in store; to contain (untapped reserves etc)
蕴涵	yùn hán	艹	to contain; to accumulate; to embrace
杂技	zá jì	木	acrobatics
杂交	zá jiāo	木	to hybridize; to crossbreed; promiscuity
杂乱无章	zá luàn wú zhāng	木	disordered and in a mess (idiom); all mixed up and chaotic
砸	zá	石	to smash; to pound; to fail
栽	zāi	木	to plant; to grow; to insert; to erect (e.g. a bus stop sign); to impose sth on sb
栽培	zāi péi	木	to grow; to cultivate; to train
宰	zǎi	宀	to slaughter; to butcher; to kill (animals etc); (coll.) to fleece; to rip off; to overcharge; (bound form) to govern; to rule
再度	zài dù	冂	once more; once again; one more time
再现	zài xiàn	冂	to recreate; to reconstruct (a historical relic)
在线	zài xiàn	土	online
在意	zài yì	土	to care about; to mind
在职	zài zhí	土	to be employed; to be in post; on-the-job
载体	zài tǐ	戈	carrier (chemistry); vector (epidemiology); vehicle or medium
攒	cuán	扌	to bring together
暂	zàn	日	temporary; Taiwan pr. [zhàn]
赞不绝口	zàn bù jué kǒu	贝	to praise without cease (idiom); praise sb to high heaven
赞美	zàn měi	贝	to admire; to praise; to eulogize
赞叹	zàn tàn	贝	to exclaim in admiration
赞叹不已	zàn tàn bù yǐ	贝	to be full of praise (idiom)
赞同	zàn tóng	贝	to approve of; to endorse; (vote) in favor
赞许	zàn xǔ	贝	to praise; to laud
赞扬	zàn yáng	贝	to praise; to approve of; to show approval
葬	zàng	艹	old variant of 葬
葬礼	zàng lǐ	艹	burial; funeral
遭殃	zāo yāng	辶	to suffer a calamity
凿	záo	凵	chisel; to bore a hole; to chisel or dig
早年	zǎo nián	日	many years ago; in the past; in one's early years
早日	zǎo rì	日	soon; at an early date; the early days; the past
枣	zǎo	木	(bound form) jujube; Chinese date (Zizyphus jujuba)
造福	zào fú	辶	to benefit (e.g. the people)
造假	zào jiǎ	辶	to counterfeit; to pass off a fake as genuine
造价	zào jià	辶	construction cost
造就	zào jiù	辶	to bring up; to train; to contribute to
造纸术	zào zhǐ shù	辶	papermaking process
噪声	zào shēng	口	noise
噪音	zào yīn	口	rumble; noise; static (in a signal)
则	zé	刂	(literary) (conjunction used to express contrast with a previous clause) but; then; (bound form) standard; norm; (bound form) principle
责备	zé bèi	贝	to blame; to criticize; condemnation
责怪	zé guài	贝	to blame; to rebuke
责任感	zé rèn gǎn	贝	sense of responsibility
贼	zéi	贝	thief; traitor; wily
增收	zēng shōu	土	to increase revenue; to increase income by (x amount); to levy (a surcharge, tax increase etc)
增添	zēng tiān	土	to add; to increase
扎根	zhā gēn	扌	to take root
渣子	zhā zi	氵	dregs; bits; dregs (of society)
闸	zhá	门	old variant of 闸; sluice; lock (on waterway)
眨眼	zhǎ yǎn	目	to blink; to wink; in the twinkling of an eye
诈骗	zhà piàn	讠	to defraud; to swindle; to blackmail
榨	zhà	木	variant of 榨; to press; to extract (juice)
窄	zhǎi	穴	narrow; narrow-minded; badly off
债务	zhài wù	亻	debt; liability; amount due
沾	zhān	氵	to moisten; to be infected by; to receive benefit or advantage through a contact
沾光	zhān guāng	氵	to bask in the light; fig. to benefit from association with sb or sth; reflected glory
粘	nián	米	variant of 黏
瞻仰	zhān yǎng	目	to revere; to admire
斩	zhǎn	车	to behead (as form of capital punishment); to chop
斩草除根	zhǎn cǎo chú gēn	车	to cut weeds and eliminate the roots (idiom); to destroy root and branch; to eliminate completely
展出	zhǎn chū	尸	to put on display; to be on show; to exhibit
展览会	zhǎn lǎn huì	尸	exhibition; show
展望	zhǎn wàng	尸	outlook; prospect; to look ahead
盏	zhǎn	皿	a small cup; classifier for lamps
崭新	zhǎn xīn	山	brand new
占卜	zhān bǔ	⺊	to divine
占用	zhàn yòng	⺊	to occupy
站立	zhàn lì	立	to stand; standing; on one's feet
绽放	zhàn fàng	纟	to blossom
蘸	zhàn	艹	to dip in (ink, sauce etc)
张灯结彩	zhāng dēng jié cǎi	弓	to be decorated with lanterns and colored banners (idiom)
张贴	zhāng tiē	弓	to post (a notice); to advertise
张扬	zhāng yáng	弓	to display ostentatiously; to bring out into the open; to make public
长辈	zhǎng bèi	长	one's elders; older generation
长达	cháng dá	长	to extend as long as; to lengthen out to
长期以来	cháng qī yǐ lái	长	for a long time
长相	zhǎng xiàng	长	appearance; looks; profile
长效	cháng xiào	长	to be effective over an extended period
长征	cháng zhēng	长	expedition; long journey
长足	cháng zú	长	remarkable (progress, improvement, expansion etc)
掌管	zhǎng guǎn	手	in charge of; to control
帐篷	zhàng peng	巾	tent
帐子	zhàng zi	巾	mosquito net
胀	zhàng	⺼	to swell; dropsical; swollen; bloated
账单	zhàng dān	贝	bill
账号	zhàng hào	贝	account; username
招标	zhāo biāo	扌	to invite bids
招待	zhāo dài	扌	to hold a reception; to offer hospitality; to entertain (guests); to serve (customers)
招待会	zhāo dài huì	扌	a reception
招揽	zhāo lǎn	扌	to attract (customers); to drum up (trade)
招募	zhāo mù	扌	to recruit; to enlist
招牌	zhāo pai	扌	signboard; shop sign; reputation of a business
招收	zhāo shōu	扌	to hire; to recruit
招数	zhāo shù	扌	move (in chess, on stage, in martial arts); gambit; trick
爪子	zhuǎ zi	爪	(animal's) claw
沼泽	zhǎo zé	氵	marsh; swamp; wetlands
召集	zhào jí	口	to convene; to gather
兆头	zhào tou	儿	omen; portent; sign
照办	zhào bàn	灬	to follow the rules; to do as instructed; to play by the book
照常	zhào cháng	灬	as usual
照例	zhào lì	灬	as a rule; as usual; usually
照料	zhào liào	灬	to tend; to take care of sb
照明	zhào míng	灬	lighting; illumination; to light up
罩	zhào	罒	cover; fish trap (basket); shade
肇事	zhào shì	聿	to cause an accident; to be responsible for an incident; to provoke a disturbance
遮	zhē	辶	to cover up (a shortcoming); to screen off; to hide
遮盖	zhē gài	辶	to hide; to cover (one's tracks)
折叠	zhé dié	扌	to fold; collapsible; folding (bicycle, antenna, bed etc)
折合	zhé hé	扌	to convert into; to amount to; to be equivalent to
折扣	zhé kòu	扌	discount
折磨	zhé mó	扌	to torment; to torture
折射	zhé shè	扌	to refract; refraction; to reflect (in the figurative sense: to show the nature of)
折腾	zhē teng	扌	to toss from side to side (e.g. sleeplessly); to repeat sth over and over again; to torment sb
这会儿	zhè huì r	辶	(coll.) now; this moment; also pr. [zhè huǐ r]
这样一来	zhè yàng yī lái	辶	thus; if this happens then
着力	zhuó lì	目	to put effort into sth; to try really hard
着落	zhuó luò	目	whereabouts; place to settle; reliable source (of funds etc)
着迷	zháo mí	目	to be fascinated; to be captivated
着实	zhuó shí	目	truly; indeed; severely
着手	zhuó shǒu	目	to put one's hand to it; to start out on a task; to set out
着想	zhuó xiǎng	目	to give thought (to others); to consider (other people's needs); also pr. [zháo xiǎng]
着眼	zhuó yǎn	目	to have one's eyes on (a goal); having sth in mind; to concentrate
着眼于	zhuóyǎn yú	目	Focus on
着重	zhuó zhòng	目	to put emphasis on; to stress
针锋相对	zhēn fēng xiāng duì	钅	to oppose each other with equal harshness (idiom); tit for tat; measure for measure
针灸	zhēn jiǔ	钅	acupuncture and moxibustion; to give or have acupuncture and moxibustion
侦察	zhēn chá	亻	to investigate a crime; to scout; to reconnoiter
珍藏	zhēn cáng	王	a collection of rare and valuable items; to collect (such items)
珍视	zhēn shì	王	to place great importance on; to treasure
珍重	zhēn zhòng	王	precious; extremely valuable; (honorific) Please take good care of yourself!
真假	zhēn jiǎ	目	genuine or fake; true or false
真空	zhēn kōng	目	vacuum
真情	zhēn qíng	目	real situation; the truth
真是的	zhēn shi de	目	Really! (interj. of annoyance or frustration)
真心	zhēn xīn	目	sincere; heartfelt
真挚	zhēn zhì	目	sincere; sincerity
诊所	zhěn suǒ	讠	clinic
枕头	zhěn tou	木	pillow
阵容	zhèn róng	阝	troop arrangement; battle formation; lineup (of a sports team etc)
阵营	zhèn yíng	阝	group of people; camp; faction
振奋	zhèn fèn	扌	to stir oneself up; to raise one's spirits; to inspire
振兴	zhèn xīng	扌	to revive; to revitalize; to invigorate; to re-energize
振作	zhèn zuò	扌	to bestir oneself; to pull oneself together; to cheer up
镇定	zhèn dìng	钅	calm; unperturbed; cool
震	zhèn	雨	to shake; to vibrate; to jolt
震动	zhèn dòng	雨	to shake; to vibrate; to strongly affect
震撼	zhèn hàn	雨	to shake; to shock; to stun
争吵	zhēng chǎo	亅	to quarrel; dispute
争端	zhēng duān	亅	dispute; controversy; conflict
争分夺秒	zhēng fēn duó miǎo	亅	lit. fight minutes, snatch seconds (idiom); a race against time; making every second count
争光	zhēng guāng	亅	to win an honor; to strive to win a prize
争气	zhēng qì	亅	to work hard for sth; to resolve on improvement; determined not to fall short
争先恐后	zhēng xiān kǒng hòu	亅	striving to be first and fearing to be last (idiom); outdoing one another
争执	zhēng zhí	亅	to dispute; to disagree; to argue opinionatedly
征	zhēng	彳	journey; trip; expedition
征集	zhēng jí	彳	to collect; to recruit
征收	zhēng shōu	彳	to levy (a tax); to expropriate
挣扎	zhēng zhá	扌	to struggle
睁	zhēng	目	to open (one's eyes)
蒸	zhēng	艹	to evaporate; (of cooking) to steam; torch made from hemp stalks or bamboo (old)
拯救	zhěng jiù	扌	to save; to rescue
整合	zhěng hé	攵	to conform; to integrate
整洁	zhěng jié	攵	neatly; tidy
整数	zhěng shù	攵	whole number; integer (math.); round figure
正面	zhèng miàn	止	front; obverse side; right side
正能量	zhèng néng liàng	止	positive energy; positivity
正视	zhèng shì	止	to face squarely; to meet head on; to face up to
正直	zhèng zhí	止	upright; upstanding; honest
正宗	zhèng zōng	止	orthodox school; fig. traditional; old school
证人	zhèng rén	讠	witness
郑重	zhèng zhòng	阝	serious; solemn; earnest
症结	zhēng jié	疒	hard lump in the abdomen (in Chinese medicine); crux of an issue; main point in an argument
之	zhī	丿	(possessive particle, literary equivalent of 的); him; her
之所以	zhī suǒ yǐ	丿	(after a noun N and before a predicate P) the reason why N P; Example: 我之所以讨厌他 "the reason why I dislike him (is ...)"
支票	zhī piào	支	check (bank); cheque
支柱	zhī zhù	支	mainstay; pillar; prop
汁	zhī	氵	juice
芝麻	zhī ma	艹	sesame (seed)
芝士	zhī shì	艹	cheese (loanword)
知己	zhī jǐ	矢	to know oneself; to be intimate or close; intimate friend
知觉	zhī jué	矢	perception; consciousness
知名度	zhī míng dù	矢	reputation; profile; familiarity in the public consciousness
知识分子	zhī shi fèn zǐ	矢	intellectual; intelligentsia; learned person
知足	zhī zú	矢	content with one's situation; to know contentment (hence happiness)
肢体	zhī tǐ	⺼	limb; limbs and trunk; body
脂肪	zhī fáng	⺼	fat (in the body, in a plant, or in food)
执法	zhí fǎ	扌	to enforce a law; law enforcement
执意	zhí yì	扌	to be determined to; to insist on
执照	zhí zhào	扌	license; permit
执着	zhí zhuó	扌	to be strongly attached to; to be dedicated; to cling to
直奔	zhí bèn	目	to go straight to; to make a beeline for
直达	zhí dá	目	to reach (a place) directly; (transportation) to reach the destination without changing service or without stopping; (of a train, flight etc) direct; nonstop
直观	zhí guān	目	direct observation; directly perceived through the senses; intuitive
直径	zhí jìng	目	diameter
直觉	zhí jué	目	intuition
直视	zhí shì	目	to look straight at
直至	zhí zhì	目	lasting until; up till (the present)
值钱	zhí qián	亻	valuable; costly; expensive
职权	zhí quán	耳	authority; power over others
职业病	zhí yè bìng	耳	occupational disease
职员	zhí yuán	耳	office worker; staff member
止步	zhǐ bù	止	to halt; to stop; to go no farther
止咳	zhǐ ké	止	to suppress coughing
止血	zhǐ xuè	止	to staunch (bleeding); hemostatic (drug)
旨在	zhǐ zài	日	to have as its purpose; to be intended to; to aim to (do sth)
指点	zhǐ diǎn	扌	to point out; to indicate; to give directions
指教	zhǐ jiào	扌	to give advice or comments
指令	zhǐ lìng	扌	order; command; instruction
指南	zhǐ nán	扌	to guide; guidebook
指南针	zhǐ nán zhēn	扌	compass
指手画脚	zhǐ shǒu huà jiǎo	扌	to gesticulate while talking (idiom); to explain by waving one's hands; to criticize or give orders summarily
指望	zhǐ wàng	扌	to count on; to hope for; prospect; hope
指向	zhǐ xiàng	扌	to point towards; aimed at; facing
指引	zhǐ yǐn	扌	to guide; to show; to point (the way)
至此	zhì cǐ	至	up until now; so far
至关重要	zhì guān zhòng yào	至	extremely important; vital; crucial
志气	zhì qì	心	ambition; resolve; backbone
制	zhì	刂	system; to control; to regulate
制裁	zhì cái	刂	to punish; punishment; sanctions (incl. economic)
制服	zhì fú	刂	to subdue; to check; to bring under control
制品	zhì pǐn	刂	products; goods
制止	zhì zhǐ	刂	to curb; to put a stop to; to stop
治学	zhì xué	氵	scholarship; high-level study; to do scholarly research
治愈	zhì yù	氵	to cure; to restore to health; uplifting; heartwarming
质地	zhì dì	厂	texture; background (texture); grain
质朴	zhì pǔ	厂	simple; plain; unadorned
质问	zhì wèn	厂	to question; to ask questions; to inquire
质疑	zhì yí	厂	to call into question; to question (truth or validity)
秩序	zhì xù	禾	order (orderly); order (sequence); social order
致	zhì	至	(bound form) fine; delicate; exquisite
致辞	zhì cí	至	to express in words or writing; to make a speech (esp. short introduction, vote of thanks, afterword, funeral homily etc); to address (an audience)
致富	zhì fù	至	to become rich
致敬	zhì jìng	至	to salute; to pay one's respects to; to pay tribute to
致力于	zhìlìyú	至	Dedicate
致命	zhì mìng	至	fatal; mortal; deadly
致使	zhì shǐ	至	to cause; to result in
窒息	zhì xī	穴	to choke; to stifle; to suffocate
智商	zhì shāng	日	IQ (intelligence quotient)
滞后	zhì hòu	氵	to lag behind
滞留	zhì liú	氵	(of a person) to remain in (a place) (due to circumstances that prevent one leaving); to be stranded; (of sth that would typically dissipate, e.g. floodwater, pollutants) to remain; to linger
置	zhì	罒	to install; to place; to put
中国画	Zhōng guó huà	丨	Chinese painting
中立	zhōng lì	丨	neutral; neutrality
中途	zhōng tú	丨	midway
中型	zhōng xíng	丨	medium sized
中性	zhōng xìng	丨	neutral
中旬	zhōng xún	丨	middle third of a month
中庸	zhōng yōng	丨	golden mean (Confucianism); (literary) (of person) mediocre; ordinary
中止	zhōng zhǐ	丨	to cease; to suspend; to break off
忠诚	zhōng chéng	心	devoted; loyal; fidelity
忠实	zhōng shí	心	faithful
忠于	zhōng yú	心	to be loyal to
忠贞	zhōng zhēn	心	loyal and dependable
终结	zhōng jié	纟	end; conclusion; to come to an end; to terminate (sth)
终究	zhōng jiū	纟	in the end; after all is said and done
终生	zhōng shēng	纟	throughout one's life; lifetime; lifelong
衷心	zhōng xīn	衣	heartfelt; wholehearted; cordial
肿瘤	zhǒng liú	⺼	tumor
种族	zhǒng zú	禾	race; ethnicity
仲裁	zhòng cái	亻	arbitration
众人	zhòng rén	人	everyone
众所周知	zhòng suǒ zhōu zhī	人	as everyone knows (idiom)
众志成城	zhòng zhì chéng chéng	人	unity of will is an impregnable stronghold (idiom)
重播	chóng bō	里	to replay; to rerun; (agriculture) to reseed
重创	zhòng chuāng	里	to inflict heavy losses; to inflict serious damage
重叠	chóng dié	里	to overlap; to superimpose; to telescope
重返	chóng fǎn	里	to return to
重合	chóng hé	里	to match up; to coincide
重量级	zhòng liàng jí	里	heavyweight (boxing etc)
重任	zhòng rèn	里	heavy responsibility
重伤	zhòng shāng	里	seriously hurt; serious injury
重申	chóng shēn	里	to reaffirm; to reiterate
重现	chóng xiàn	里	to reappear
重心	zhòng xīn	里	center of gravity; central core; main part
重型	zhòng xíng	里	heavy; heavy duty; large caliber
重中之重	zhòng zhōng zhī zhòng	里	of the utmost importance; of highest priority
周边	zhōu biān	口	periphery; rim; surroundings
周到	zhōu dào	口	thoughtful; considerate; attentive
周密	zhōu mì	口	careful; thorough; meticulous
周旋	zhōu xuán	口	to mix with others; to socialize; to deal with
昼夜	zhòu yè	尸	day and night; period of 24 hours; continuously, without stop
皱	zhòu	皮	to wrinkle; wrinkled; to crease
骤然	zhòu rán	马	suddenly; abruptly
朱红	zhū hóng	木	vermilion
株	zhū	木	tree trunk; stump (tree root); a plant
诸多	zhū duō	讠	(used for abstract things) a good deal, a lot of
诸如此类	zhū rú cǐ lèi	讠	things like this (idiom); and so on; and the rest; etc
竹竿	zhú gān	竹	bamboo; bamboo pole
逐年	zhú nián	辶	year after year; with each passing year; over the years
主	zhǔ	丶	owner; master; host
主编	zhǔ biān	丶	editor in chief
主妇	zhǔ fù	丶	housewife; woman of senior authority in a household; the lady of the house
主力	zhǔ lì	丶	main force; main strength of an army
主权	zhǔ quán	丶	sovereignty
主人公	zhǔ rén gōng	丶	hero (of a novel or film); main protagonist
主食	zhǔ shí	丶	staple food
主题歌	zhǔ tí gē	丶	theme song
主演	zhǔ yǎn	丶	to act the leading role (in a movie or a play); to star; lead actor
主页	zhǔ yè	丶	home page
主义	zhǔ yì	丶	-ism; ideology
主宰	zhǔ zǎi	丶	to dominate; to rule; to dictate
拄	zhǔ	扌	to lean on; to prop on
嘱咐	zhǔ fù	口	to tell; to exhort; injunction
瞩目	zhǔ mù	目	to focus attention upon
住处	zhù chù	亻	residence; dwelling
住户	zhù hù	亻	household; inhabitant; householder
住宿	zhù sù	亻	to stay at; lodging; accommodation
住址	zhù zhǐ	亻	address
助威	zhù wēi	力	to cheer for; to encourage; to boost the morale of
注	zhù	氵	to inject; to pour into; to concentrate
注定	zhù dìng	氵	to foreordain; to be bound to; to be destined to
注入	zhù rù	氵	to pour into; to empty into
贮藏	zhù cáng	贝	to store up; to hoard; deposits
筑	zhù	⺮	five-string lute; Taiwan pr. [zhú]
铸造	zhù zào	钅	to cast (pour metal into a mold)
拽	yè	扌	to drag; to haul
专程	zhuān chéng	一	specifically; specially (for that purpose)
专柜	zhuān guì	一	sales counter dedicated to a certain kind of product (e.g. alcohol)
专栏	zhuān lán	一	special column
专卖店	zhuān mài diàn	一	specialty store
专人	zhuān rén	一	specialist; person appointed for specific task
专长	zhuān cháng	一	specialty; special knowledge or ability
专著	zhuān zhù	一	monograph; specialized text
专职	zhuān zhí	一	special duty; assigned full time to a task
专制	zhuān zhì	一	autocracy; dictatorship
专注	zhuān zhù	一	to focus; to concentrate; to give one's full attention
砖	zhuān	石	variant of 砖
转播	zhuǎn bō	车	relay; broadcast (on radio or TV)
转达	zhuǎn dá	车	to pass on; to convey; to communicate
转机	zhuǎn jī	车	(to take) a turn for the better; to change planes
转交	zhuǎn jiāo	车	to pass on to sb; to carry and give to sb else
转型	zhuǎn xíng	车	to undergo fundamental change; to transition; to transform; to update (to a new model of product)
转学	zhuǎn xué	车	to change schools; to transfer to another college
转眼	zhuǎn yǎn	车	in a flash; in the blink of an eye; to glance
转悠	zhuàn you	车	to roll; to wander around; to appear repeatedly
转载	zhuǎn zǎi	车	to forward (a shipment); to reprint sth published elsewhere; Taiwan pr. [zhuǎn zài]
转折	zhuǎn zhé	车	shift in the trend of events; turnaround; plot shift in a book
转折点	zhuǎn zhé diǎn	车	turning point; breaking point
撰写	zhuàn xiě	扌	to write; to compose
庄稼	zhuāng jia	广	farm crop
庄严	zhuāng yán	广	solemn; dignified; stately
庄园	zhuāng yuán	广	manor; feudal land; villa and park
桩	zhuāng	木	stump; stake; pile
装扮	zhuāng bàn	衣	to decorate; to adorn; to dress up
壮	zhuàng	士	to strengthen; strong; robust
壮大	zhuàng dà	士	to expand; to strengthen
壮胆	zhuàng dǎn	士	to get one’s courage up; to embolden
壮丽	zhuàng lì	士	magnificence; magnificent; majestic
壮实	zhuàng shi	士	robust; sturdy
状元	zhuàng yuán	犬	top scorer in the palace examination (highest rank of the Imperial examination system); see 眼 and 花; top scorer in college entrance examination 考
撞击	zhuàng jī	扌	to strike; to hit; to ram
追悼会	zhuī dào huì	辶	memorial service; funeral service
追赶	zhuī gǎn	辶	to pursue; to chase after; to accelerate
追溯	zhuī sù	辶	lit. to go upstream; to trace sth back to; to date from
追随	zhuī suí	辶	to follow; to accompany
追尾	zhuī wěi	辶	to tailgate; to hit the car in front as a result of tailgating
追问	zhuī wèn	辶	to question closely; to investigate in detail; to examine minutely
追逐	zhuī zhú	辶	to chase; to pursue vigorously
追踪	zhuī zōng	辶	to follow a trail; to trace; to pursue
坠	zhuì	土	to fall; to drop; to weigh down
准许	zhǔn xǔ	冫	to allow; to grant; to permit
准则	zhǔn zé	冫	norm; standard; criterion
卓越	zhuó yuè	十	outstanding; surpassing; distinguished
拙劣	zhuō liè	扌	clumsy; botched
捉迷藏	zhuō mí cáng	扌	to play hide-and-seek
灼热	zhuó rè	火	burning hot; scorching
酌情	zhuó qíng	酉	to use discretion; to take circumstances into account; to make allowances pertinent to a situation
兹	zī	艹	now; here; this
姿势	zī shì	女	posture; position
姿态	zī tài	女	attitude; posture; stance
资本主义	zī běn zhǔ yì	贝	capitalism
资历	zī lì	贝	qualifications; experience; seniority
资深	zī shēn	贝	veteran (journalist etc); senior; highly experienced
资讯	zī xùn	贝	information
滋润	zī rùn	氵	moist; humid; to moisten
滋味	zī wèi	氵	taste; flavor; feeling
字迹	zì jì	子	handwriting
字幕	zì mù	子	caption; subtitle
字体	zì tǐ	子	calligraphic style; typeface; font
字眼	zì yǎn	子	wording
自卑	zì bēi	自	to have low self-esteem; to abase oneself
自称	zì chēng	自	to call oneself; to claim to be; to profess
自发	zì fā	自	spontaneous
自费	zì fèi	自	at one's own expense; self-funded
自负	zì fù	自	conceited; to take responsibility
自理	zì lǐ	自	to take care of oneself; to provide for oneself
自力更生	zì lì gēng shēng	自	regeneration through one's own effort (idiom); self-reliance
自立	zì lì	自	independent; self-reliant; self-sustaining
自强不息	zì qiáng bù xī	自	to strive unremittingly; self-improvement
自然而然	zì rán ér rán	自	involuntary; automatically
自然界	zì rán jiè	自	nature; the natural world
自如	zì rú	自	unobstructed; unconstrained; smoothly
自始至终	zì shǐ zhì zhōng	自	from start to finish (idiom)
自私	zì sī	自	selfish; selfishness
自私自利	zì sī zì lì	自	everything for self and selfish profit (idiom); with no regard for others; selfish; mercenary
自卫	zì wèi	自	to defend oneself; self-defense
自相矛盾	zì xiāng máo dùn	自	to contradict oneself; self-contradictory; inconsistent
自信心	zì xìn xīn	自	self-confidence
自行	zì xíng	自	voluntary; autonomous; by oneself
自以为是	zì yǐ wéi shì	自	to believe oneself infallible (idiom); to be opinionated
自由自在	zì yóu zì zài	自	free and easy (idiom); carefree; leisurely
自责	zì zé	自	to blame oneself
自助	zì zhù	自	self-service
自尊	zì zūn	自	self-respect; self-esteem; ego
自尊心	zì zūn xīn	自	self-respect; self-esteem; ego
子弟	zǐ dì	子	child; the younger generation
子孙	zǐ sūn	子	offspring; posterity
宗	zōng	宀	school; sect; purpose
宗旨	zōng zhǐ	宀	objective; aim; goal
综上所述	zōng shàng suǒ shù	纟	to summarize; to sum up
总的来说	zǒng de lái shuō	心	generally speaking; to sum up; in summary
总额	zǒng é	心	total (amount or value)
总而言之	zǒng ér yán zhī	心	in short; in a word; in brief
总计	zǒng jì	心	(grand) total
纵观	zòng guān	纟	to survey comprehensively; an overall survey
纵横交错	zòng héng jiāo cuò	纟	criss-crossed (idiom)
纵然	zòng rán	纟	even if; even though
纵容	zòng róng	纟	to indulge; to connive at
纵深	zòng shēn	纟	depth (from front to rear); depth (into a territory); span (of time)
粽子	zòng zi	米	glutinous rice and choice of filling wrapped in leaves and steamed or boiled
走过场	zǒu guò chǎng	走	to go through the motions
走后门	zǒu hòu mén	走	lit. to enter by the back door; fig. to gain influence by pull or unofficial channels; back door or under the counter connections
走近	zǒu jìn	走	to approach; to draw near to
走廊	zǒu láng	走	corridor; aisle; hallway
走投无路	zǒu tóu wú lù	走	to be at an impasse (idiom); in a tight spot; at the end of one's rope
走弯路	zǒu wān lù	走	to take an indirect route; to waste one's time by using an inappropriate method
奏效	zòu xiào	大	to show results; to be effective
揍	zòu	扌	to hit; to beat (sb); (coll.) to smash (sth)
租赁	zū lìn	禾	to rent; to lease; to hire
足迹	zú jì	足	footprint; track; spoor
足智多谋	zú zhì duō móu	足	resourceful; full of stratagems
阻挡	zǔ dǎng	阝	to stop; to resist; to obstruct
阻拦	zǔ lán	阝	to stop; to obstruct
阻力	zǔ lì	阝	resistance; drag
阻挠	zǔ náo	阝	to thwart; to obstruct (sth)
组建	zǔ jiàn	纟	to organize; to set up; to establish
组装	zǔ zhuāng	纟	to assemble; to put together
祖传	zǔ chuán	礻	passed on from ancestors; handed down from generation to generation
祖籍	zǔ jí	礻	ancestral hometown; original domicile (and civil registration)
祖先	zǔ xiān	礻	ancestors; forebears; (biology) ancestral species; ancient species from which present-day species evolved
祖宗	zǔ zōng	礻	ancestor; forebear
钻空子	zuān kòng zi	钅	to take advantage of a loophole; to exploit an advantage; to seize the opportunity (esp. to do sth bad)
钻石	zuàn shí	钅	diamond
钻研	zuān yán	钅	to study meticulously; to delve into
嘴唇	zuǐ chún	口	lip
罪犯	zuì fàn	罒	criminal
罪魁祸首	zuì kuí huò shǒu	罒	criminal ringleader, main offender (idiom); main culprit; fig. main cause of a disaster
尊贵	zūn guì	寸	respected; respectable; honorable
尊严	zūn yán	寸	dignity; sanctity; honor
遵循	zūn xún	辶	to follow; to abide by; to comply with
遵照	zūn zhào	辶	in accordance with; to follow (the rules)
琢磨	zhuó mó	王	to carve and polish (jade); to polish and refine a literary work
左顾右盼	zuǒ gù yòu pàn	工	glancing to left and right (idiom); to look all around
佐料	zuǒ liào	亻	condiments; seasoning
作弊	zuò bì	亻	to practice fraud; to cheat; to engage in corrupt practices
作对	zuò duì	亻	to set oneself against; to oppose; to make a pair
作风	zuò fēng	亻	style; style of work; way
作客	zuò kè	亻	to live somewhere as a visitor; to stay with sb as a guest; to sojourn
作物	zuò wù	亻	crop
坐落	zuò luò	土	to be situated; to be located (of a building)
座谈	zuò tán	广	to have an informal discussion
座右铭	zuò yòu míng	广	motto; maxim
做生意	zuò shēng yì	亻	to do business
做证	zuò zhèng	亻	variant of 作证
''';

/* the seven tabs in order: levels 1 to 6 then the advanced band */
const hskLevelStrs = [
  hsk1Str,
  hsk2Str,
  hsk3Str,
  hsk4Str,
  hsk5Str,
  hsk6Str,
  hsk79Str
];

/* the tone marks and the capitals fold back to their plain letter so
   that the word list and its letter bar follow the plain a to z
   order: the accented vowels of the pinyin would otherwise sort
   after the z of Unicode, and the capitals of the proper nouns
   before the a */
const _plain = {
  '\u0101': 'a', '\u00e1': 'a', '\u01ce': 'a', '\u00e0': 'a',
  '\u0113': 'e', '\u00e9': 'e', '\u011b': 'e', '\u00e8': 'e',
  '\u00ea': 'e',
  '\u012b': 'i', '\u00ed': 'i', '\u01d0': 'i', '\u00ec': 'i',
  '\u014d': 'o', '\u00f3': 'o', '\u01d2': 'o', '\u00f2': 'o',
  '\u016b': 'u', '\u00fa': 'u', '\u01d4': 'u', '\u00f9': 'u',
  '\u01d6': 'u', '\u01d8': 'u', '\u01da': 'u', '\u01dc': 'u',
  '\u00fc': 'u',
  '\u0144': 'n', '\u0148': 'n', '\u01f9': 'n',
};

String pinyinPlain(String pinyin) {
  final b = StringBuffer();
  for (final c in pinyin.toLowerCase().split('')) {
    b.write(_plain[c] ?? c);
  }
  return b.toString();
}

/* the words of one tab ( 1 to 7 ), sorted by plain pinyin once and
   for all, the raw pinyin breaking the ties */
List<HskWord> hskWords(int level) {
  final out = <HskWord>[];
  for (final line in hskLevelStrs[level - 1].split('\n')) {
    if (line.isEmpty) continue;
    final p1 = line.indexOf('\t');
    final p2 = line.indexOf('\t', p1 + 1);
    final p3 = line.indexOf('\t', p2 + 1);
    out.add(HskWord(line.substring(0, p1), line.substring(p1 + 1, p2),
        line.substring(p2 + 1, p3), line.substring(p3 + 1)));
  }
  final keys = {for (final w in out) w: pinyinPlain(w.pinyin)};
  out.sort((a, b) {
    final k = keys[a]!.compareTo(keys[b]!);
    return k != 0 ? k : a.pinyin.compareTo(b.pinyin);
  });
  return out;
}
