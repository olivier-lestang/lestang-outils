/* The vocabulary of the HSK 3.0, the official word lists of the 2021
   standard ( GF 0025-2021 ): seven constants, one per tab of the screen,
   one word per line, the simplified hanzi, a tab, the pinyin reading, a
   tab, the radical of the first character of the word, a tab, then the
   English meaning ( CC-CEDICT, CC BY-SA 4.0, via the
   complete-hsk-vocabulary repository of drkameleon, licence MIT; the
   lists of words themselves are facts ); the last constant gathers the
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
爱	ài	爫	
爱好	ài hào	爫	
八	bā	八	
爸	bà	父	
爸爸	bà ba	父	
吧	bā	口	
白	Bái	白	
白天	bái tiān	白	
百	Bǎi	白	
班	Bān	王	
半	bàn	十	
半年	bàn nián	十	
半天	bàn tiān	十	
帮	bāng	巾	
帮忙	bāng máng	巾	
包	Bāo	勹	
包子	bāo zi	勹	
杯	bēi	木	
杯子	bēi zi	木	
北	běi	匕	
北边	běi biān	匕	
北京	Běi jīng	匕	
本	běn	木	
本子	běn zi	木	
比	Bǐ	比	
别	Bié	刂	
别的	bié de	刂	
别人	bié ren	刂	
病	bìng	疒	
病人	bìng rén	疒	
不	bù	一	
不大	bù dà	一	
不对	bù duì	一	
不客气	bù kè qi	一	
不用	bù yòng	一	
菜	cài	艹	
茶	chá	艹	
差	chā	工	
常	Cháng	巾	
常常	cháng cháng	巾	
唱	chàng	口	
唱歌	chàng gē	口	
车	Chē	车	
车票	chē piào	车	
车上	chē shàng	车	
车站	chē zhàn	车	
吃	chī	口	
吃饭	chī fàn	口	
出	chū	凵	
出来	chū lái	凵	
出去	chū qù	凵	
穿	chuān	穴	
床	chuáng	广	
次	cì	欠	
从	cóng	人	
错	Cuò	钅	
打	dá	扌	
打车	dǎ chē	扌	
打电话	dǎ diàn huà	扌	
打开	dǎ kāi	扌	
打球	dǎ qiú	扌	
大	dà	大	
大学	Dà xué	大	
大学生	dà xué shēng	大	
到	dào	刂	
地	de	土	
地点	dì diǎn	土	
地方	dì fāng	土	
地上	dì shang	土	
地图	dì tú	土	
的	de	白	
得到	dé dào	彳	
等	děng	⺮	
弟	dì	弓	
弟弟	dì di	弓	
第	dì	⺮	
第二	dì èr	⺮	
点	diǎn	灬	
电	diàn	曰	
电话	diàn huà	曰	
电脑	diàn nǎo	曰	
电视	diàn shì	曰	
电视机	diàn shì jī	曰	
电影	diàn yǐng	曰	
电影院	diàn yǐng yuàn	曰	
东	Dōng	一	
东边	dōng bian	一	
东西	dōng xī	一	
动	dòng	力	
动作	dòng zuò	力	
都	Dū	阝	
读	dòu	讠	
读书	dú shū	讠	
对	duì	寸	
对不起	duì bu qǐ	寸	
多	duō	夕	
多少	duō shǎo	夕	
饿	è	饣	
儿子	ér zi	儿	
二	èr	二	
饭	fàn	饣	
饭店	fàn diàn	饣	
房间	fáng jiān	户	
房子	fáng zi	户	
放	fàng	攵	
放假	fàng jià	攵	
放学	fàng xué	攵	
飞	fēi	飞	
飞机	fēi jī	飞	
非常	fēi cháng	非	
分	fēn	刀	
风	fēng	风	
干	Gān	十	
干净	gān jìng	十	
干什么	gàn shén me	十	
高	Gāo	高	
高兴	gāo xìng	高	
告诉	gào sù	口	
哥	gē	口	
哥哥	gē ge	口	
歌	gē	欠	
个	gě	丨	
给	gěi	纟	
跟	gēn	足	
工人	gōng rén	工	
工作	gōng zuò	工	
关	Guān	丷	
关上	guān shàng	丷	
贵	guì	贝	
国	Guó	囗	
国家	guó jiā	囗	
国外	guó wài	囗	
过	Guō	辶	
还	Huán	辶	
还是	hái shi	辶	
还有	hái yǒu	辶	
孩子	hái zi	子	
汉语	Hàn yǔ	氵	
汉字	hàn zì	氵	
好	hǎo	女	
好吃	hǎo chī	女	
好看	hǎo kàn	女	
好听	hǎo tīng	女	
好玩儿	hǎo wán r	女	
号	háo	口	
喝	hē	口	
和	Hé	口	
很	hěn	彳	
后	Hòu	口	
后边	hòu bian	口	
后天	hòu tiān	口	
花	Huā	艹	
话	huà	讠	
坏	huài	土	
回	huí	囗	
回答	huí dá	囗	
回到	huí dào	囗	
回家	huí jiā	囗	
回来	huí lai	囗	
回去	huí qu	囗	
会	huì	人	
火车	huǒ chē	火	
机场	jī chǎng	木	
机票	jī piào	木	
鸡蛋	jī dàn	鸟	
几	jī	几	
记	jì	讠	
记得	jì de	讠	
记住	jì zhu	讠	
家	jiā	宀	
家里	jiā lǐ	宀	
家人	jiā rén	宀	
间	jiān	门	
见	jiàn	见	
见面	jiàn miàn	见	
叫	jiào	口	
教	Jiào	攵	
教学楼	jiào xué lóu	攵	
介绍	jiè shào	人	
姐	jiě	女	
姐姐	jiě jie	女	
今年	jīn nián	人	
今天	jīn tiān	人	
进	jìn	辶	
进来	jìn lái	辶	
进去	jìn qù	辶	
九	jiǔ	乙	
就	jiù	尢	
觉得	jué de	见	
开	kāi	廾	
开车	kāi chē	廾	
开会	kāi huì	廾	
开玩笑	kāi wán xiào	廾	
看	kān	目	
看病	kàn bìng	目	
看到	kàn dào	目	
看见	kàn jiàn	目	
考	kǎo	耂	
考试	kǎo shì	耂	
渴	kě	氵	
课	kè	讠	
课本	kè běn	讠	
课文	kè wén	讠	
口	kǒu	口	
块	kuài	土	
快	kuài	忄	
来	lái	木	
来到	lái dào	木	
老	lǎo	老	
老人	lǎo rén	老	
老师	lǎo shī	老	
了	le	亅	
累	lěi	糸	
冷	Lěng	冫	
里	Lǐ	里	
里边	lǐ bian	里	
两	liǎng	一	
零	líng	雨	
六	liù	八	
楼	Lóu	木	
楼上	lóu shàng	木	
楼下	lóu xià	木	
路	Lù	足	
路口	lù kǒu	足	
路上	lù shang	足	
妈	mā	女	
妈妈	mā ma	女	
马路	mǎ lù	马	
马上	mǎ shàng	马	
吗	má	口	
买	mǎi	大	
慢	màn	忄	
忙	máng	忄	
毛	Máo	毛	
没	méi	氵	
没关系	méi guān xi	氵	
没什么	méi shén me	氵	
没事儿	méi shì r	氵	
没有	méi yǒu	氵	
妹	mèi	女	
妹妹	mèi mei	女	
门	Mén	门	
门口	mén kǒu	门	
门票	mén piào	门	
们	men	亻	
米饭	mǐ fàn	米	
面包	miàn bāo	面	
面条儿	miàn tiáo r	面	
名字	míng zi	口	
明白	míng bai	日	
明年	míng nián	日	
明天	míng tiān	日	
拿	ná	手	
哪	nǎ	口	
哪儿	nǎ r	口	
哪里	nǎ lǐ	口	
哪些	nǎ xiē	口	
那	Nā	阝	
那边	nà bian	阝	
那儿	nà r	阝	
那里	nà li	阝	
那些	nà xiē	阝	
奶	nǎi	女	
奶奶	nǎi nai	女	
男	nán	田	
男孩儿	nán hái r	田	
男朋友	nán péng you	田	
男人	nán rén	田	
男生	nán shēng	田	
南	Nán	十	
南边	nán bian	十	
难	nán	又	
呢	ne	口	
能	Néng	⺼	
你	nǐ	亻	
你们	nǐ men	亻	
年	Nián	干	
您	nín	心	
牛奶	niú nǎi	牛	
女	nǚ	女	
女儿	nǚ ér	女	
女孩儿	nǚ hái r	女	
女朋友	nǚ péng you	女	
女人	nǚ rén	女	
女生	nǚ shēng	女	
旁边	páng biān	方	
跑	páo	足	
朋友	péng you	月	
票	piào	示	
七	qī	一	
起	qǐ	走	
起床	qǐ chuáng	走	
起来	qǐ lai	走	
汽车	qì chē	氵	
前	qián	刂	
前边	qián bian	刂	
前天	qián tiān	刂	
钱	Qián	钅	
钱包	qián bāo	钅	
请	qǐng	讠	
请假	qǐng jià	讠	
请进	qǐng jìn	讠	
请问	qǐng wèn	讠	
请坐	qǐng zuò	讠	
球	qiú	王	
去	qù	厶	
去年	qù nián	厶	
热	rè	灬	
人	rén	人	
认识	rèn shi	讠	
认真	rèn zhēn	讠	
日	Rì	日	
日期	rì qī	日	
肉	ròu	肉	
三	Sān	一	
山	Shān	山	
商场	shāng chǎng	口	
商店	shāng diàn	口	
上	shǎng	一	
上班	shàng bān	一	
上边	shàng bian	一	
上车	shàng chē	一	
上次	shàng cì	一	
上课	shàng kè	一	
上网	shàng wǎng	一	
上午	shàng wǔ	一	
上学	shàng xué	一	
少	shǎo	小	
身上	shēn shang	身	
身体	shēn tǐ	身	
什么	shén me	亻	
生病	shēng bìng	生	
生气	shēng qì	生	
生日	shēng rì	生	
十	shí	十	
时候	shí hou	日	
时间	shí jiān	日	
事	shì	亅	
试	shì	讠	
是	shì	日	
是不是	shì bù shì	日	
手	shǒu	手	
手机	shǒu jī	手	
书	Shū	丨	
书包	shū bāo	丨	
书店	shū diàn	丨	
树	shù	木	
谁	shéi	讠	
水	Shuǐ	水	
水果	shuǐ guǒ	水	
睡	shuì	目	
睡觉	shuì jiào	目	
说	shuì	讠	
说话	shuō huà	讠	
四	sì	囗	
送	sòng	辶	
岁	suì	山	
他	tā	亻	
他们	tā men	亻	
她	tā	女	
她们	tā men	女	
太	tài	大	
天	tiān	大	
天气	tiān qì	大	
听	yǐn	口	
听到	tīng dào	口	
听见	tīng jiàn	口	
听写	tīng xiě	口	
同学	tóng xué	口	
图书馆	tú shū guǎn	囗	
外	wài	夕	
外边	wài bian	夕	
外国	wài guó	夕	
外语	wài yǔ	夕	
玩儿	wán r	王	
晚	wǎn	日	
晚饭	wǎn fàn	日	
晚上	wǎn shang	日	
网上	wǎng shàng	网	
网友	wǎng yǒu	网	
忘	wàng	心	
忘记	wàng jì	心	
问	wèn	门	
我	wǒ	戈	
我们	wǒ men	戈	
五	wǔ	二	
午饭	wǔ fàn	十	
洗	xǐ	氵	
洗手间	xǐ shǒu jiān	氵	
喜欢	xǐ huan	口	
西	Xī	西	
西边	xī biān	西	
下	xià	一	
下班	xià bān	一	
下边	xià bian	一	
下车	xià chē	一	
下次	xià cì	一	
下课	xià kè	一	
下午	xià wǔ	一	
下雨	xià yǔ	一	
先	xiān	儿	
先生	xiān sheng	儿	
现在	xiàn zài	王	
想	xiǎng	心	
小	xiǎo	小	
小孩儿	xiǎo hái r	小	
小姐	xiǎo jie	小	
小朋友	xiǎo péng yǒu	小	
小时	xiǎo shí	小	
小学	xiǎo xué	小	
小学生	xiǎo xué shēng	小	
笑	xiào	⺮	
写	xiě	冖	
谢谢	xiè xie	讠	
新	Xīn	斤	
新年	xīn nián	斤	
星期	xīng qī	日	
星期日	Xīng qī rì	日	
星期天	Xīng qī tiān	日	
行	háng	行	
休息	xiū xi	亻	
学	xué	子	
学生	xué sheng	子	
学习	xué xí	子	
学校	xué xiào	子	
学院	xué yuàn	子	
要	yāo	覀	
也	Yě	乚	
页	xié	页	
爷爷	yé ye	父	
一	yī	一	
一半	yī bàn	一	
一边	yī biān	一	
一点儿	yī diǎn r	一	
一会儿	yī huì r	一	
一块儿	yī kuài r	一	
一起	yī qǐ	一	
一下儿	yī xià r	一	
一些	yī xiē	一	
一样	yī yàng	一	
衣服	yī fu	衣	
医生	yī shēng	匸	
医院	yī yuàn	匸	
用	yòng	用	
有	yǒu	月	
有的	yǒu de	月	
有名	yǒu míng	月	
有时	yǒu shí	月	
有时候	yǒu shí hou	月	
有些	yǒu xiē	月	
有一些	yǒu yī xiē	月	
有用	yǒu yòng	月	
右	yòu	口	
右边	yòu bian	口	
雨	yǔ	雨	
元	Yuán	儿	
远	yuǎn	辶	
月	yuè	月	
再	zài	冂	
再见	zài jiàn	冂	
在	zài	土	
在家	zài jiā	土	
早	zǎo	日	
早饭	zǎo fàn	日	
早上	zǎo shang	日	
怎么	zěn me	心	
站	zhàn	立	
找	zhǎo	扌	
找到	zhǎo dào	扌	
这	zhè	辶	
这边	zhè biān	辶	
这儿	zhè r	辶	
这里	zhè lǐ	辶	
这些	zhè xiē	辶	
着	zhāo	目	
真	zhēn	目	
真的	zhēn de	目	
正	zhēng	止	
正在	zhèng zài	止	
知道	zhī dào	矢	
知识	zhī shi	矢	
中	Zhōng	丨	
中国	Zhōng guó	丨	
中间	zhōng jiān	丨	
中文	Zhōng wén	丨	
中午	zhōng wǔ	丨	
中学	zhōng xué	丨	
中学生	zhōng xué shēng	丨	
重	chóng	里	
重要	zhòng yào	里	
住	zhù	亻	
准备	zhǔn bèi	冫	
桌子	zhuō zi	木	
字	zì	子	
子	zǐ	子	
走	zǒu	走	
走路	zǒu lù	走	
最	zuì	曰	
最好	zuì hǎo	曰	
最后	zuì hòu	曰	
昨天	zuó tiān	日	
左	Zuǒ	工	
左边	zuǒ bian	工	
坐	Zuò	土	
坐下	zuò xia	土	
做	zuò	亻	
''';

const hsk2Str = '''
啊	ā	口	
爱情	ài qíng	爫	
爱人	ài ren	爫	
安静	ān jìng	宀	
安全	ān quán	宀	
白色	bái sè	白	
班长	bān zhǎng	王	
办	bàn	力	
办法	bàn fǎ	力	
办公室	bàn gōng shì	力	
半夜	bàn yè	十	
帮助	bāng zhù	巾	
饱	bǎo	饣	
报名	bào míng	扌	
报纸	bào zhǐ	扌	
北方	běi fāng	匕	
背	bēi	⺼	
比如	bǐ rú	比	
比如说	bǐ rú shuō	比	
笔	bǐ	⺮	
笔记	bǐ jì	⺮	
笔记本	bǐ jì běn	⺮	
必须	bì xū	心	
边	biān	辶	
变	biàn	又	
变成	biàn chéng	又	
便宜	biàn yí	亻	
遍	biàn	辶	
表	biǎo	衣	
不错	bù cuò	一	
不但	bù dàn	一	
不够	bù gòu	一	
不过	bù guò	一	
不好意思	bù hǎo yì si	一	
不久	bù jiǔ	一	
不满	bù mǎn	一	
不如	bù rú	一	
不少	bù shǎo	一	
不太	bù tài	一	
不同	bù tóng	一	
不行	bù xíng	一	
不要	bù yào	一	
不一定	bù yī dìng	一	
不一会儿	bù yīhuǐr5	一	
部分	bù fen	阝	
才	cái	扌	
菜单	cài dān	艹	
参观	cān guān	厶	
参加	cān jiā	厶	
草	cǎo	艹	
草地	cǎo dì	艹	
层	céng	尸	
查	Zhā	木	
差不多	chà bu duō	工	
常见	cháng jiàn	巾	
常用	cháng yòng	巾	
场	cháng	土	
超过	chāo guò	走	
超市	chāo shì	走	
车辆	chē liàng	车	
称	chèn	禾	
成	Chéng	戈	
成绩	chéng jì	戈	
成为	chéng wéi	戈	
出发	chū fā	凵	
出国	chū guó	凵	
出口	chū kǒu	凵	
出门	chū mén	凵	
出生	chū shēng	凵	
出现	chū xiàn	凵	
出院	chū yuàn	凵	
出租	chū zū	凵	
出租车	chū zū chē	凵	
船	chuán	舟	
吹	chuī	口	
春节	Chūn jié	日	
春天	chūn tiān	日	
词	cí	讠	
词典	cí diǎn	讠	
词语	cí yǔ	讠	
从小	cóng xiǎo	人	
答应	dā ying	⺮	
打工	dǎ gōng	扌	
打算	dǎ suàn	扌	
打印	dǎ yìn	扌	
大部分	dà bù fen	大	
大大	dà dà	大	
大多数	dà duō shù	大	
大海	dà hǎi	大	
大家	dà jiā	大	
大量	dà liàng	大	
大门	Dà mén	大	
大人	dà ren	大	
大声	dà shēng	大	
大小	dà xiǎo	大	
大衣	dà yī	大	
大自然	dà zì rán	大	
带	dài	巾	
带来	dài lái	巾	
单位	dān wèi	丷	
但	dàn	亻	
但是	dàn shì	亻	
蛋	Dàn	虫	
当	dāng	⺌	
当时	dāng shí	⺌	
到处	dào chù	刂	
倒	dǎo	亻	
道	dào	辶	
道理	dào li	辶	
道路	dào lù	辶	
地球	dì qiú	土	
地铁	dì tiě	土	
地铁站	dì tiě zhàn	土	
的话	de huà	白	
得	dé	彳	
得出	dé chū	彳	
灯	dēng	火	
等到	děng dào	⺮	
等于	děng yú	⺮	
低	dī	亻	
点头	diǎn tóu	灬	
店	diàn	广	
掉	diào	扌	
东北	Dōng běi	一	
东方	Dōng fāng	一	
东南	dōng nán	一	
冬天	dōng tiān	⺀	
懂	dǒng	忄	
懂得	dǒng de	忄	
动物	dòng wù	力	
动物园	dòng wù yuán	力	
读音	dú yīn	讠	
度	dù	广	
短	duǎn	矢	
短信	duǎn xìn	矢	
段	Duàn	殳	
队	duì	阝	
队长	duì zhǎng	阝	
对话	duì huà	寸	
对面	duì miàn	寸	
多久	duō jiǔ	夕	
多么	duō me	夕	
多数	duō shù	夕	
多云	duō yún	夕	
而且	ér qiě	而	
发	fā	又	
发现	fā xiàn	又	
饭馆	fàn guǎn	饣	
方便	fāng biàn	方	
方便面	fāng biàn miàn	方	
方法	fāng fǎ	方	
方面	fāng miàn	方	
方向	fāng xiàng	方	
放下	fàng xià	攵	
放心	fàng xīn	攵	
分开	fēn kāi	刀	
分数	fēn shù	刀	
分钟	fēn zhōng	刀	
份	fèn	亻	
封	Fēng	寸	
服务	fú wù	月	
复习	fù xí	夊	
该	gāi	讠	
改	gǎi	攵	
改变	gǎi biàn	攵	
感到	gǎn dào	心	
感动	gǎn dòng	心	
感觉	gǎn jué	心	
感谢	gǎn xiè	心	
干杯	gān bēi	十	
干活儿	gàn huó r	十	
刚	gāng	刂	
刚才	gāng cái	刂	
刚刚	gāng gang	刂	
高级	gāo jí	高	
高中	gāo zhōng	高	
个子	gè zi	丨	
更	gēng	曰	
公共汽车	gōng gòng qì chē	八	
公交车	gōng jiāo chē	八	
公斤	gōng jīn	八	
公里	gōng lǐ	八	
公路	gōng lù	八	
公平	gōng píng	八	
公司	gōng sī	八	
公园	gōng yuán	八	
狗	gǒu	犭	
够	gòu	夕	
故事	gù shì	攵	
故意	gù yì	攵	
顾客	gù kè	页	
关机	guān jī	丷	
关心	guān xīn	丷	
观点	guān diǎn	见	
广场	guǎng chǎng	广	
广告	guǎng gào	广	
国际	guó jì	囗	
过来	guò lái	辶	
过年	guò nián	辶	
过去	guò qù	辶	
海	Hǎi	氵	
海边	hǎi biān	氵	
喊	hǎn	口	
好处	hǎo chǔ	女	
好多	hǎo duō	女	
好久	hǎo jiǔ	女	
好人	hǎo rén	女	
好事	hǎo shì	女	
好像	hǎo xiàng	女	
合适	hé shì	口	
河	hé	氵	
黑	Hēi	黑	
黑板	hēi bǎn	黑	
黑色	hēi sè	黑	
红	Hóng	纟	
红色	hóng sè	纟	
后来	hòu lái	口	
忽然	hū rán	心	
湖	hú	氵	
护照	hù zhào	扌	
花园	huā yuán	艹	
画	huà	田	
画儿	huà r	田	
画家	huà jiā	田	
坏处	huài chu	土	
坏人	huài rén	土	
换	huàn	扌	
欢迎	huān yíng	欠	
黄	Huáng	黄	
黄色	huáng sè	黄	
回国	huí guó	囗	
活动	huó dòng	氵	
或	huò	戈	
或者	huò zhě	戈	
机会	jī huì	木	
鸡	jī	鸟	
级	jí	纟	
急	jí	心	
计划	jì huà	讠	
计算机	jì suàn jī	讠	
加	Jiā	力	
加油	jiā yóu	力	
家庭	jiā tíng	宀	
家长	jiā zhǎng	宀	
假	gēi	亻	
假期	jià qī	亻	
检查	jiǎn chá	木	
见到	jiàn dào	见	
见过	jiànguò	见	
件	jiàn	亻	
健康	jiàn kāng	亻	
讲	jiǎng	讠	
讲话	jiǎng huà	讠	
交	jiāo	亠	
交给	jiāo gěi	亠	
交朋友	jiāo péng you	亠	
交通	jiāo tōng	亠	
角	Jué	角	
角度	jiǎo dù	角	
饺子	jiǎo zi	饣	
脚	jiǎo	⺼	
叫作	jiào zuò	口	
教师	jiào shī	攵	
教室	jiào shì	攵	
教学	jiāo xué	攵	
教育	jiào yù	攵	
接	jiē	扌	
接到	jiē dào	扌	
接受	jiē shòu	扌	
接下来	jiē xià lái	扌	
接着	jiē zhe	扌	
街	jiē	行	
节	jiē	艹	
节目	jié mù	艹	
节日	jié rì	艹	
结果	jiē guǒ	纟	
借	jiè	亻	
今后	jīn hòu	人	
斤	jīn	斤	
近	jìn	辶	
进入	jìn rù	辶	
进行	jìn xíng	辶	
经常	jīng cháng	纟	
经过	jīng guò	纟	
经理	jīng lǐ	纟	
酒	jiǔ	酉	
酒店	jiǔ diàn	酉	
就要	jiù yào	尢	
举	jǔ	丶	
举手	jǔ shǒu	丶	
举行	jǔ xíng	丶	
句	gōu	口	
句子	jù zi	口	
卡	kǎ	卜	
开机	kāi jī	廾	
开心	kāi xīn	廾	
开学	kāi xué	廾	
看法	kàn fǎ	目	
考生	kǎo shēng	耂	
靠	kào	非	
科	kē	禾	
科学	kē xué	禾	
科学家	kē xué jiā	禾	
可爱	kě ài	口	
可能	kě néng	口	
可怕	kě pà	口	
可是	kě shì	口	
可以	kě yǐ	口	
克	Kè	儿	
刻	kè	刂	
客人	kè rén	宀	
课堂	kè táng	讠	
空气	kōng qì	穴	
哭	kū	口	
快餐	kuài cān	忄	
快点儿	kuài diǎn r	忄	
快乐	kuài lè	忄	
快要	kuài yào	忄	
筷子	kuài zi	⺮	
拉	lā	扌	
来自	lái zì	木	
蓝	Lán	艹	
蓝色	lán sè	艹	
篮球	lán qiú	⺮	
老年	lǎo nián	老	
老朋友	lǎo péng you	老	
老是	lǎo shi	老	
离	chī	禸	
离开	lí kāi	禸	
礼物	lǐ wù	礻	
里头	lǐ tou	里	
理想	lǐ xiǎng	王	
例如	lì rú	亻	
例子	lì zi	亻	
脸	liǎn	⺼	
练	liàn	纟	
练习	liàn xí	纟	
凉	Liáng	冫	
凉快	liáng kuai	冫	
亮	liàng	亠	
辆	liàng	车	
零下	líng xià	雨	
流	liú	氵	
流利	liú lì	氵	
流行	liú xíng	氵	
留	liú	田	
留下	liú xià	田	
留学生	liú xué shēng	田	
路边	lù biān	足	
旅客	lǚ kè	方	
旅行	lǚ xíng	方	
旅游	lǚ yóu	方	
绿	lǜ	纟	
绿色	lǜ sè	纟	
卖	mài	十	
满	Mǎn	氵	
满意	mǎn yì	氵	
猫	māo	犭	
米	Mǐ	米	
面	miàn	面	
面前	miàn qián	面	
名	míng	口	
名称	míng chēng	口	
名单	míng dān	口	
明星	míng xīng	日	
目的	mù dì	目	
拿出	ná chū	手	
拿到	ná dào	手	
那会儿	nà huì r	阝	
那么	nà me	阝	
那时	nà shí	阝	
那时候	nà shí hou	阝	
那样	nà yàng	阝	
南方	nán fāng	十	
难过	nán guò	又	
难看	nán kàn	又	
难受	nán shòu	又	
难题	nán tí	又	
难听	nán tīng	又	
能够	néng gòu	⺼	
年级	nián jí	干	
年轻	nián qīng	干	
鸟	diǎo	鸟	
弄	lòng	廾	
努力	nǔ lì	力	
爬	pá	爪	
爬山	pá shān	爪	
怕	Pà	忄	
排	pái	扌	
排队	pái duì	扌	
排球	pái qiú	扌	
碰	pèng	石	
碰到	pèng dào	石	
碰见	pèng jiàn	石	
篇	piān	⺮	
片	piān	片	
漂亮	piào liang	氵	
平	Píng	广	
平安	píng ān	广	
平常	píng cháng	广	
平等	píng děng	广	
平时	píng shí	广	
瓶	píng	瓦	
瓶子	píng zi	瓦	
普通	pǔ tōng	日	
普通话	pǔ tōng huà	日	
其他	qí tā	八	
其中	qí zhōng	八	
骑	jì	马	
骑车	qí chē	马	
起飞	qǐ fēi	走	
气	qì	气	
气温	qì wēn	气	
千	qiān	十	
千克	qiān kè	十	
前年	qián nián	刂	
墙	qiáng	土	
青年	qīng nián	青	
青少年	qīng shào nián	青	
轻	qīng	车	
清楚	qīng chu	氵	
晴	qíng	日	
晴天	qíng tiān	日	
请客	qǐng kè	讠	
请求	qǐng qiú	讠	
秋天	qiū tiān	禾	
求	qiú	氺	
球场	qiú chǎng	王	
球队	qiú duì	王	
球鞋	qiú xié	王	
取	qǔ	又	
取得	qǔ dé	又	
全	Quán	入	
全部	quán bù	入	
全国	quán guó	入	
全家	quán jiā	入	
全年	quán nián	入	
全身	quán shēn	入	
全体	quán tǐ	入	
然后	rán hòu	灬	
让	ràng	讠	
热情	rè qíng	灬	
人口	rén kǒu	人	
人们	rén men	人	
人数	rén shù	人	
认为	rèn wéi	讠	
日报	rì bào	日	
日子	rì zi	日	
如果	rú guǒ	女	
入口	rù kǒu	入	
商量	shāng liang	口	
商人	shāng rén	口	
上周	shàng zhōu	一	
少年	shào nián	小	
少数	shǎo shù	小	
身边	shēn biān	身	
什么样	shén me yàng	亻	
生	shēng	生	
生词	shēng cí	生	
生活	shēng huó	生	
声音	shēng yīn	士	
省	shěng	目	
十分	shí fēn	十	
实际	shí jì	宀	
实习	shí xí	宀	
实现	shí xiàn	宀	
实在	shí zài	宀	
食物	shí wù	食	
使用	shǐ yòng	亻	
市	shì	巾	
市长	shì zhǎng	巾	
事情	shì qing	亅	
收	shōu	攵	
收到	shōu dào	攵	
收入	shōu rù	攵	
手表	shǒu biǎo	手	
受到	shòu dào	又	
舒服	shū fu	舌	
熟	shú	灬	
数	shǔ	攵	
数字	shù zì	攵	
水平	shuǐ píng	水	
顺利	shùn lì	页	
说明	shuō míng	讠	
司机	sī jī	口	
送到	sòng dào	辶	
送给	sòng gěi	辶	
算	suàn	⺮	
虽然	suī rán	虫	
随便	suí biàn	阝	
随时	suí shí	阝	
所以	suǒ yǐ	户	
所有	suǒ yǒu	户	
它	tā	宀	
它们	tā men	宀	
太太	tài tai	大	
太阳	tài yang	大	
态度	tài du	心	
讨论	tǎo lùn	讠	
套	tào	大	
特别	tè bié	牛	
特点	tè diǎn	牛	
疼	téng	疒	
提	dī	扌	
提出	tí chū	扌	
提到	tí dào	扌	
提高	tí gāo	扌	
题	Tí	页	
体育	tǐ yù	亻	
体育场	tǐ yù chǎng	亻	
体育馆	tǐ yù guǎn	亻	
天上	tiān shàng	大	
条	tiáo	木	
条件	tiáo jiàn	木	
听讲	tīng jiǎng	口	
听说	tīng shuō	口	
停	tíng	亻	
停车	tíng chē	亻	
停车场	tíng chē chǎng	亻	
挺	tǐng	扌	
挺好	tǐng hǎo	扌	
通	tōng	辶	
通过	tōng guò	辶	
通知	tōng zhī	辶	
同时	tóng shí	口	
同事	tóng shì	口	
同样	tóng yàng	口	
头	tóu	大	
头发	tóu fa	大	
图片	tú piàn	囗	
推	tuī	扌	
腿	tuǐ	⺼	
外地	wài dì	夕	
外卖	wài mài	夕	
完	wán	宀	
完成	wán chéng	宀	
完全	wán quán	宀	
晚安	wǎn ān	日	
晚报	wǎn bào	日	
晚餐	wǎn cān	日	
晚会	wǎn huì	日	
碗	wǎn	石	
万	mò	一	
网	wǎng	网	
网球	wǎng qiú	网	
网站	wǎng zhàn	网	
往	wǎng	彳	
为	wéi	丶	
为什么	wèi shén me	丶	
位	wèi	亻	
味道	wèi dao	口	
喂	wéi	口	
温度	wēn dù	氵	
闻	Wén	门	
问路	wèn lù	门	
问题	wèn tí	门	
午餐	wǔ cān	十	
午睡	wǔ shuì	十	
习惯	xí guàn	冫	
洗衣机	xǐ yī jī	氵	
洗澡	xǐ zǎo	氵	
西北	Xī běi	西	
西餐	xī cān	西	
西方	Xī fāng	西	
西南	xī nán	西	
西医	xī yī	西	
下雪	xià xuě	一	
下周	xià zhōu	一	
夏天	xià tiān	夊	
相机	xiàng jī	目	
相同	xiāng tóng	目	
相信	xiāng xìn	目	
响	xiǎng	口	
想到	xiǎng dào	心	
想法	xiǎng fǎ	心	
想起	xiǎng qǐ	心	
向	Xiàng	口	
像	xiàng	亻	
小声	xiǎo shēng	小	
小时候	xiǎo shí hou	小	
小说	xiǎo shuō	小	
小心	xiǎo xīn	小	
小组	xiǎo zǔ	小	
校园	xiào yuán	木	
校长	xiào zhǎng	木	
笑话	xiào hua	⺮	
笑话儿	xiàohuar5	⺮	
鞋	xié	革	
心里	xīn li	心	
心情	xīn qíng	心	
心中	xīn zhōng	心	
新闻	xīn wén	斤	
信	xìn	亻	
信号	xìn hào	亻	
信息	xìn xī	亻	
信心	xìn xīn	亻	
信用卡	xìn yòng kǎ	亻	
星星	xīng xing	日	
行动	xíng dòng	行	
行人	xíng rén	行	
行为	xíng wéi	行	
姓	xìng	女	
姓名	xìng míng	女	
休假	xiū jià	亻	
许多	xǔ duō	讠	
选	xuǎn	辶	
学期	xué qī	子	
雪	Xuě	雨	
颜色	yán sè	页	
眼	yǎn	目	
眼睛	yǎn jing	目	
养	yǎng	丷	
样子	yàng zi	木	
药	yào	艹	
药店	yào diàn	艹	
药片	yào piàn	艹	
药水	Yào shuǐ	艹	
要求	yāo qiú	覀	
也许	yě xǔ	乚	
夜	yè	夕	
夜里	yè li	夕	
一般	yī bān	一	
一部分	yī bù fen	一	
一点点	yī diǎn diǎn	一	
一定	yī dìng	一	
一共	yī gòng	一	
一路平安	yī lù píng ān	一	
一路顺风	yī lù shùn fēng	一	
一生	yī shēng	一	
一直	yī zhí	一	
已经	yǐ jīng	己	
以后	yǐ hòu	人	
以前	yǐ qián	人	
以上	yǐ shàng	人	
以外	yǐ wài	人	
以为	yǐ wéi	人	
以下	yǐ xià	人	
椅子	yǐ zi	木	
亿	yì	亻	
意见	yì jiàn	心	
意思	yì si	心	
因为	yīn wèi	囗	
阴	Yīn	阝	
阴天	yīn tiān	阝	
音节	yīn jié	音	
音乐	yīn yuè	音	
音乐会	yīn yuè huì	音	
银行	yín háng	钅	
银行卡	yín háng kǎ	钅	
应该	yīng gāi	广	
英文	Yīng wén	艹	
英语	Yīng yǔ	艹	
影片	yǐng piàn	彡	
影响	yǐng xiǎng	彡	
永远	yǒng yuǎn	水	
油	yóu	氵	
游客	yóu kè	氵	
有点儿	yǒu diǎn r	月	
有空儿	yǒukòngr5	月	
有人	yǒu rén	月	
有一点儿	yǒu yī diǎn r	月	
有意思	yǒu yì si	月	
又	yòu	又	
友好	Yǒu hǎo	又	
鱼	Yú	鱼	
语言	yǔ yán	讠	
原来	yuán lái	厂	
原因	yuán yīn	厂	
院	yuàn	阝	
院长	yuàn zhǎng	阝	
院子	yuàn zi	阝	
愿意	yuàn yì	心	
月份	yuè fèn	月	
月亮	yuè liang	月	
越	Yuè	走	
越来越	yuè lái yuè	走	
云	yún	二	
运动	yùn dòng	辶	
咱	zá	口	
咱们	zán men	口	
脏	zàng	⺼	
早餐	zǎo cān	日	
早晨	zǎo chén	日	
早就	zǎo jiù	日	
怎么办	zěn me bàn	心	
怎么样	zěn me yàng	心	
怎样	zěn yàng	心	
占	zhān	⺊	
站住	zhàn zhù	立	
长	cháng	长	
长大	zhǎng dà	长	
找出	zhǎo chū	扌	
照顾	zhào gu	灬	
照片	zhào piàn	灬	
照相	zhào xiàng	灬	
这么	zhè me	辶	
这时	zhè shí	辶	
这时候	zhè shíhòu	辶	
这样	zhè yàng	辶	
真正	zhēn zhèng	目	
正常	zhèng cháng	止	
正好	zhèng hǎo	止	
正确	zhèng què	止	
正是	zhèng shì	止	
直接	zhí jiē	目	
只	zhǐ	口	
只能	zhǐ néng	口	
只要	zhǐ yào	口	
纸	zhǐ	纟	
中餐	zhōng cān	丨	
中级	zhōng jí	丨	
中年	zhōng nián	丨	
中小学	zhōng xiǎo xué	丨	
中心	zhōng xīn	丨	
中医	Zhōng yī	丨	
重点	chóng diǎn	里	
重复	chóng fù	里	
重视	zhòng shì	里	
重新	chóng xīn	里	
周	Zhōu	口	
周末	zhōu mò	口	
周年	zhōu nián	口	
主人	zhǔ rén	丶	
主要	zhǔ yào	丶	
住房	zhù fáng	亻	
住院	zhù yuàn	亻	
装	zhuāng	衣	
准确	zhǔn què	冫	
字典	zì diǎn	子	
自己	zì jǐ	自	
自行车	zì xíng chē	自	
自由	zì yóu	自	
走过	zǒu guò	走	
走进	zǒu jìn	走	
走开	zǒu kāi	走	
租	zū	禾	
组	Zǔ	纟	
组成	zǔ chéng	纟	
组长	zǔ zhǎng	纟	
嘴	zuǐ	口	
最近	zuì jìn	曰	
作家	zuò jiā	亻	
作文	zuò wén	亻	
作业	zuò yè	亻	
作用	zuò yòng	亻	
座	zuò	广	
座位	zuò wèi	广	
做到	zuò dào	亻	
做法	zuò fǎ	亻	
做饭	zuò fàn	亻	
''';

const hsk3Str = '''
爱心	ài xīn	爫	
安排	ān pái	宀	
安装	ān zhuāng	宀	
按	àn	扌	
按照	àn zhào	扌	
把	bǎ	扌	
把握	bǎ wò	扌	
白菜	bái cài	白	
班级	bān jí	王	
搬	bān	扌	
搬家	bān jiā	扌	
板	bǎn	木	
办理	bàn lǐ	力	
保	Bǎo	亻	
保安	bǎo ān	亻	
保持	bǎo chí	亻	
保存	bǎo cún	亻	
保护	bǎo hù	亻	
保留	bǎo liú	亻	
保险	bǎo xiǎn	亻	
保证	bǎo zhèng	亻	
报	bào	扌	
报到	bào dào	扌	
报道	bào dào	扌	
报告	bào gào	扌	
北部	běi bù	匕	
背后	bèi hòu	⺼	
被	bèi	衤	
被子	bèi zi	衤	
本来	běn lái	木	
本领	běn lǐng	木	
本事	běn shì	木	
比较	bǐ jiào	比	
比例	bǐ lì	比	
比赛	bǐ sài	比	
必然	bì rán	心	
必要	bì yào	心	
变化	biàn huà	又	
变为	biàn wéi	又	
标题	biāo tí	木	
标准	biāo zhǔn	木	
表达	biǎo dá	衣	
表格	biǎo gé	衣	
表面	biǎo miàn	衣	
表明	biǎo míng	衣	
表现	biǎo xiàn	衣	
表演	biǎo yǎn	衣	
并	Bīng	干	
并且	bìng qiě	干	
播出	bō chū	扌	
播放	bō fàng	扌	
补	bǔ	衤	
补充	bǔ chōng	衤	
不安	bù ān	一	
不必	bù bì	一	
不得不	bù dé bù	一	
不断	bù duàn	一	
不光	bù guāng	一	
不仅	bù jǐn	一	
不论	bù lùn	一	
布	bù	巾	
步	Bù	止	
部	bù	阝	
部门	bù mén	阝	
部长	bù zhǎng	阝	
才能	cái néng	扌	
采取	cǎi qǔ	釆	
采用	cǎi yòng	釆	
彩色	cǎi sè	彡	
曾经	céng jīng	曰	
产生	chǎn shēng	亠	
厂	hǎn	厂	
场合	chǎng hé	土	
场所	chǎng suǒ	土	
超级	chāo jí	走	
朝	Cháo	月	
吵	chǎo	口	
吵架	chǎo jià	口	
衬衫	chèn shān	衤	
衬衣	chèn yī	衤	
称为	chēng wéi	禾	
成功	Chéng gōng	戈	
成果	chéng guǒ	戈	
成就	chéng jiù	戈	
成立	chéng lì	戈	
成熟	chéng shú	戈	
成员	chéng yuán	戈	
成长	chéng zhǎng	戈	
城	chéng	土	
城市	chéng shì	土	
程度	chéng dù	禾	
持续	chí xù	扌	
充满	chōng mǎn	儿	
初	chū	刀	
初步	chū bù	刀	
初级	chū jí	刀	
初一	chū yī	刀	
初中	chū zhōng	刀	
除了	chú le	阝	
处理	chǔ lǐ	夂	
传	chuán	亻	
传播	chuán bō	亻	
传来	chuán lái	亻	
传说	chuán shuō	亻	
创新	chuàng xīn	刂	
创业	chuàng yè	刂	
创造	chuàng zào	刂	
创作	chuàng zuò	刂	
从来	cóng lái	人	
从前	cóng qián	人	
从事	cóng shì	人	
村	cūn	木	
存	cún	子	
存在	cún zài	子	
错误	cuò wù	钅	
达到	dá dào	辶	
打破	dǎ pò	扌	
打听	dǎ ting	扌	
大夫	dà fū	大	
大概	dà gài	大	
大使馆	dà shǐ guǎn	大	
大约	dà yuē	大	
代	dài	亻	
代表	dài biǎo	亻	
代表团	dài biǎo tuán	亻	
带动	dài dòng	巾	
带领	dài lǐng	巾	
单元	dān yuán	丷	
当初	dāng chū	⺌	
当地	dāng dì	⺌	
当然	dāng rán	⺌	
当中	dāng zhōng	⺌	
刀	Dāo	刀	
导演	dǎo yǎn	寸	
到达	dào dá	刂	
到底	dào dǐ	刂	
地区	dì qū	土	
得分	dé fēn	彳	
等待	děng dài	⺮	
底下	dǐ xia	广	
电视剧	diàn shì jù	曰	
电视台	diàn shì tái	曰	
电台	diàn tái	曰	
电子邮件	diàn zǐ yóu jiàn	曰	
调	diào	讠	
调查	diào chá	讠	
调整	tiáo zhěng	讠	
订	dìng	讠	
定期	dìng qī	宀	
东部	dōng bù	一	
动力	dòng lì	力	
动人	dòng rén	力	
读者	dú zhě	讠	
短处	duǎn chù	矢	
短裤	duǎn kù	矢	
短期	duǎn qī	矢	
断	duàn	斤	
队员	duì yuán	阝	
对待	duì dài	寸	
对方	duì fāng	寸	
对手	duì shǒu	寸	
对象	duì xiàng	寸	
顿	dùn	页	
发表	fā biǎo	又	
发出	fā chū	又	
发达	fā dá	又	
发动	fā dòng	又	
发明	fā míng	又	
发生	fā shēng	又	
发送	fā sòng	又	
发言	fā yán	又	
发展	fā zhǎn	又	
反对	fǎn duì	又	
反复	fǎn fù	又	
反应	fǎn yìng	又	
反正	fǎn zhèng	又	
范围	fàn wéi	艹	
方式	fāng shì	方	
防	fáng	阝	
防止	fáng zhǐ	阝	
房东	fáng dōng	户	
房屋	fáng wū	户	
房租	fáng zū	户	
访问	fǎng wèn	讠	
放到	fàng dào	攵	
飞行	fēi xíng	飞	
费	Fèi	贝	
费用	fèi yòng	贝	
分别	fēn bié	刀	
分配	fēn pèi	刀	
分组	fēn zǔ	刀	
丰富	fēng fù	丨	
风险	fēng xiǎn	风	
否定	fǒu dìng	口	
否认	fǒu rèn	口	
服务员	fú wù yuán	月	
服装	fú zhuāng	月	
福	Fú	礻	
父母	fù mǔ	父	
父亲	fù qīn	父	
付	Fù	亻	
负责	fù zé	贝	
复印	fù yìn	夊	
复杂	fù zá	夊	
富	Fù	宀	
改进	gǎi jìn	攵	
改造	gǎi zào	攵	
概念	gài niàn	木	
赶	gǎn	走	
赶到	gǎn dào	走	
赶紧	gǎn jǐn	走	
赶快	gǎn kuài	走	
敢	gǎn	攵	
感冒	gǎn mào	心	
感情	gǎn qíng	心	
感受	gǎn shòu	心	
干吗	gàn má	十	
高速	gāo sù	高	
高速公路	gāo sù gōng lù	高	
告别	gào bié	口	
歌迷	gē mí	欠	
歌声	gē shēng	欠	
歌手	gē shǒu	欠	
个人	gè rén	丨	
个性	gè xìng	丨	
各	gè	口	
各地	gè dì	口	
各位	gè wèi	口	
各种	gè zhǒng	口	
各自	gè zì	口	
根本	gēn běn	木	
更加	gèng jiā	曰	
工厂	gōng chǎng	工	
工程师	gōng chéng shī	工	
工夫	gōng fū	工	
工具	gōng jù	工	
工业	gōng yè	工	
工资	gōng zī	工	
公布	gōng bù	八	
公共	gōng gòng	八	
公开	gōng kāi	八	
公民	gōng mín	八	
公务员	gōng wù yuán	八	
功夫	gōng fu	力	
功课	gōng kè	力	
功能	gōng néng	力	
共同	gòng tóng	八	
共有	gòng yǒu	八	
姑娘	gū niang	女	
古	Gǔ	口	
古代	gǔ dài	口	
故乡	gù xiāng	攵	
挂	guà	扌	
关系	guān xi	丷	
关注	guān zhù	丷	
观察	guān chá	见	
观看	guān kàn	见	
观念	guān niàn	见	
观众	guān zhòng	见	
管	Guǎn	⺮	
管理	guǎn lǐ	⺮	
光	guāng	儿	
光明	guāng míng	儿	
广播	guǎng bō	广	
广大	guǎng dà	广	
规定	guī dìng	见	
规范	guī fàn	见	
国内	guó nèi	囗	
国庆	Guó qìng	囗	
果然	guǒ rán	木	
果汁	guǒ zhī	木	
过程	guò chéng	辶	
哈哈	hā hā	口	
海关	hǎi guān	氵	
害怕	hài pà	宀	
好好	hǎo hǎo	女	
好奇	hào qí	女	
合	gě	口	
合法	hé fǎ	口	
合格	hé gé	口	
合理	hé lǐ	口	
合作	hé zuò	口	
和平	Hé píng	口	
红茶	hóng chá	纟	
红酒	hóng jiǔ	纟	
后果	hòu guǒ	口	
后面	hòu mian	口	
后年	hòu nián	口	
互联网	Hù lián wǎng	二	
互相	hù xiāng	二	
华人	Huá rén	十	
化	huā	匕	
划船	huá chuán	刂	
话剧	huà jù	讠	
话题	huà tí	讠	
环	Huán	王	
环保	huán bǎo	王	
环境	huán jìng	王	
欢乐	huān lè	欠	
会议	huì yì	人	
会员	huì yuán	人	
活	huó	氵	
火	Huǒ	火	
机器	jī qì	木	
积极	jī jí	禾	
积极性	jī jí xìng	禾	
基本	jī běn	土	
基本上	jī běn shang	土	
基础	jī chǔ	土	
及时	jí shí	又	
极了	jí le	木	
集体	jí tǐ	隹	
集中	jí zhōng	隹	
计算	jì suàn	讠	
记录	jì lù	讠	
记者	jì zhě	讠	
纪录	jì lù	纟	
纪念	jì niàn	纟	
技术	jì shù	扌	
继续	jì xù	纟	
加工	jiā gōng	力	
加快	jiā kuài	力	
加强	jiā qiáng	力	
家具	jiā jù	宀	
家属	jiā shǔ	宀	
家乡	jiā xiāng	宀	
价格	jià gé	亻	
价钱	jià qian	亻	
价值	jià zhí	亻	
架	jià	木	
坚持	jiān chí	土	
坚决	jiān jué	土	
坚强	jiān qiáng	土	
简单	jiǎn dān	⺮	
简直	jiǎn zhí	⺮	
建	jiàn	廴	
建成	jiàn chéng	廴	
建立	jiàn lì	廴	
建设	jiàn shè	廴	
建议	jiàn yì	廴	
将近	jiāng jìn	丬	
将来	jiāng lái	丬	
交费	jiāo fèi	亠	
交警	jiāo jǐng	亠	
交流	jiāo liú	亠	
交往	jiāo wǎng	亠	
交易	jiāo yì	亠	
较	jiào	车	
教材	jiào cái	攵	
教练	jiào liàn	攵	
接待	jiē dài	扌	
接近	jiē jìn	扌	
节约	jié yuē	艹	
结合	jié hé	纟	
结婚	jié hūn	纟	
结实	jiē shí	纟	
结束	jié shù	纟	
解决	jiě jué	角	
解开	jiě kāi	角	
金	Jīn	金	
金牌	jīn pái	金	
仅	jǐn	亻	
仅仅	jǐn jǐn	亻	
尽量	jǐn liàng	尸	
紧	jǐn	糸	
紧急	jǐn jí	糸	
紧张	jǐn zhāng	糸	
近期	jìn qī	辶	
进步	jìn bù	辶	
进一步	jìn yī bù	辶	
进展	jìn zhǎn	辶	
京剧	Jīng jù	亠	
经济	jīng jì	纟	
经历	jīng lì	纟	
经验	jīng yàn	纟	
经营	jīng yíng	纟	
精彩	jīng cǎi	米	
精神	jīng shén	米	
景色	jǐng sè	日	
警察	jǐng chá	言	
静	jìng	青	
久	jiǔ	丿	
旧	jiù	日	
救	jiù	攵	
就是	jiù shì	尢	
就业	jiù yè	尢	
举办	jǔ bàn	丶	
具体	jù tǐ	八	
具有	jù yǒu	八	
剧场	jù chǎng	刂	
据说	jù shuō	扌	
决定	jué dìng	冫	
决赛	jué sài	冫	
决心	jué xīn	冫	
绝对	jué duì	纟	
咖啡	kā fēi	口	
开发	kāi fā	廾	
开放	kāi fàng	廾	
开始	kāi shǐ	廾	
开业	kāi yè	廾	
开展	kāi zhǎn	廾	
看起来	kàn qǐ lai	目	
看上去	kàn shang qu	目	
考验	kǎo yàn	耂	
科技	kē jì	禾	
可靠	kě kào	口	
可乐	kě lè	口	
克服	kè fú	儿	
客观	kè guān	宀	
课程	kè chéng	讠	
空	kōng	穴	
空调	kōng tiáo	穴	
空儿	kòng r	穴	
恐怕	kǒng pà	心	
裤子	kù zi	衤	
快速	kuài sù	忄	
困	kùn	囗	
困难	kùn nan	囗	
浪费	làng fèi	氵	
老百姓	lǎo bǎi xìng	老	
老板	lǎo bǎn	老	
老太太	lǎo tài tai	老	
老头儿	lǎo tóu r	老	
乐	Lè	丿	
乐队	yuè duì	丿	
乐观	lè guān	丿	
类	lèi	大	
类似	lèi sì	大	
离婚	lí hūn	禸	
里面	lǐ miàn	里	
理发	lǐ fà	王	
理解	lǐ jiě	王	
理论	lǐ lùn	王	
理由	lǐ yóu	王	
力	Lì	力	
力量	lì liang	力	
立刻	lì kè	立	
利用	lì yòng	刂	
连	Lián	辶	
连忙	lián máng	辶	
连续	lián xù	辶	
连续剧	lián xù jù	辶	
联合	lián hé	耳	
联合国	Lián hé guó	耳	
联系	lián xì	耳	
凉水	liáng shuǐ	冫	
领	lǐng	页	
领导	lǐng dǎo	页	
领先	lǐng xiān	页	
另外	lìng wài	口	
另一方面	lìng yī fāng miàn	口	
留学	liú xué	田	
龙	Lóng	龙	
录	lù	彐	
录音	lù yīn	彐	
路线	lù xiàn	足	
旅馆	lǚ guǎn	方	
旅行社	lǚ xíng shè	方	
绿茶	lǜ chá	纟	
乱	luàn	乚	
落后	luò hòu	艹	
麻烦	má fan	麻	
马	Mǎ	马	
满足	mǎn zú	氵	
慢慢	màn màn	忄	
毛病	máo bìng	毛	
没用	méi yòng	氵	
媒体	méi tǐ	女	
每	měi	母	
美	Měi	羊	
美好	měi hǎo	羊	
美丽	měi lì	羊	
美食	měi shí	羊	
美术	měi shù	羊	
美元	Měi yuán	羊	
迷	mí	辶	
面对	miàn duì	面	
面积	miàn jī	面	
民间	mín jiān	民	
民族	mín zú	民	
明确	míng què	日	
明显	míng xiǎn	日	
命运	mìng yùn	口	
某	mǒu	木	
母亲	mǔ qīn	母	
木头	mù tou	木	
目标	mù biāo	目	
目前	mù qián	目	
奶茶	nǎi chá	女	
男子	nán zǐ	田	
南部	nán bù	十	
难道	nán dào	又	
难度	nán dù	又	
内	nèi	入	
内容	nèi róng	入	
内心	nèi xīn	入	
能不能	néng bùnéng	⺼	
能力	néng lì	⺼	
年初	nián chū	干	
年代	nián dài	干	
年底	nián dǐ	干	
年纪	nián jì	干	
念	niàn	心	
牛	Niú	牛	
农村	nóng cūn	冖	
农民	nóng mín	冖	
农业	nóng yè	冖	
女子	nǚ zǐ	女	
暖和	nuǎn huo	日	
拍	pāi	扌	
排名	pái míng	扌	
牌子	pái zi	片	
派	pài	氵	
判断	pàn duàn	刂	
胖	pán	⺼	
跑步	pǎo bù	足	
配	pèi	酉	
配合	pèi hé	酉	
批评	pī píng	扌	
批准	pī zhǔn	扌	
皮	Pí	皮	
皮包	pí bāo	皮	
啤酒	pí jiǔ	口	
票价	piào jià	示	
评价	píng jià	讠	
苹果	píng guǒ	艹	
破	pò	石	
破坏	pò huài	石	
普遍	pǔ biàn	日	
普及	pǔ jí	日	
期	qī	月	
齐	Qí	齐	
其次	qí cì	八	
其实	qí shí	八	
奇怪	qí guài	大	
气候	qì hòu	气	
千万	qiān wàn	十	
前后	qián hòu	刂	
前进	qián jìn	刂	
前面	qián miàn	刂	
前往	qián wǎng	刂	
强	Qiáng	弓	
强大	qiáng dà	弓	
强调	qiáng diào	弓	
强烈	qiáng liè	弓	
桥	qiáo	木	
巧	qiǎo	工	
亲	qīn	立	
亲切	qīn qiè	立	
亲人	qīn rén	立	
亲自	qīn zì	立	
情感	qíng gǎn	忄	
情况	qíng kuàng	忄	
请教	qǐng jiào	讠	
庆祝	qìng zhù	广	
球迷	qiú mí	王	
区	Oū	匸	
区别	qū bié	匸	
取消	qǔ xiāo	又	
去世	qù shì	厶	
全场	quán chǎng	入	
全面	quán miàn	入	
全球	quán qiú	入	
缺	quē	缶	
缺点	quē diǎn	缶	
缺少	quē shǎo	缶	
确保	què bǎo	石	
确定	què dìng	石	
确实	què shí	石	
裙子	qún zi	衤	
群	qún	羊	
热爱	rè ài	灬	
热烈	rè liè	灬	
人才	rén cái	人	
人工	rén gōng	人	
人类	rén lèi	人	
人民	rén mín	人	
人民币	rén mín bì	人	
人群	rén qún	人	
人生	rén shēng	人	
人员	rén yuán	人	
认出	rèn chū	讠	
认得	rèn de	讠	
认可	rèn kě	讠	
任	Rén	亻	
任何	rèn hé	亻	
任务	rèn wu	亻	
仍	réng	亻	
仍然	réng rán	亻	
日常	rì cháng	日	
容易	róng yì	宀	
如何	rú hé	女	
散步	sàn bù	攵	
沙发	shā fā	氵	
沙子	shā zi	氵	
伤	shāng	亻	
伤心	shāng xīn	亻	
商品	shāng pǐn	口	
商业	shāng yè	口	
上来	shàng lái	一	
上面	shàng miàn	一	
上去	shàng qù	一	
上升	shàng shēng	一	
上衣	shàng yī	一	
设备	shè bèi	讠	
设计	shè jì	讠	
设立	shè lì	讠	
社会	shè huì	礻	
身份证	shēn fèn zhèng	身	
深	shēn	氵	
深刻	shēn kè	氵	
深入	shēn rù	氵	
升	shēng	十	
生产	shēng chǎn	生	
生存	shēng cún	生	
生动	shēng dòng	生	
生命	shēng mìng	生	
生意	shēng yì	生	
生长	shēng zhǎng	生	
声明	shēng míng	士	
胜	shèng	⺼	
胜利	shèng lì	⺼	
失去	shī qù	大	
石头	shí tou	石	
石油	shí yóu	石	
时	shí	日	
时代	Shí dài	日	
时刻	shí kè	日	
实际上	shí jì shàng	宀	
实力	shí lì	宀	
实行	shí xíng	宀	
实验	shí yàn	宀	
实验室	shí yàn shì	宀	
食品	shí pǐn	食	
使	shǐ	亻	
始终	shǐ zhōng	女	
世纪	shì jì	一	
世界	shì jiè	一	
世界杯	Shì jiè bēi	一	
市场	shì chǎng	巾	
事故	shì gù	亅	
事件	shì jiàn	亅	
事实	shì shí	亅	
事实上	shì shí shàng	亅	
事业	shì yè	亅	
试题	shì tí	讠	
试验	shì yàn	讠	
室	Shì	宀	
适合	shì hé	辶	
适应	shì yìng	辶	
适用	shì yòng	辶	
收费	shōu fèi	攵	
收看	shōu kàn	攵	
收听	shōu tīng	攵	
收音机	shōu yīn jī	攵	
手续	shǒu xù	手	
手指	shǒu zhǐ	手	
首都	shǒu dū	首	
首先	shǒu xiān	首	
受	shòu	又	
受伤	shòu shāng	又	
书架	shū jià	丨	
输	shū	车	
输入	shū rù	车	
熟人	shú rén	灬	
属	shǔ	尸	
属于	shǔ yú	尸	
束	Shù	木	
数量	shù liàng	攵	
双	Shuāng	又	
双方	shuāng fāng	又	
思想	sī xiǎng	心	
死	sǐ	歹	
速度	sù dù	辶	
随	Suí	阝	
所	suǒ	户	
所长	suǒ cháng	户	
台	Tái	口	
谈	Tán	讠	
谈话	tán huà	讠	
谈判	tán pàn	讠	
汤	Tāng	氵	
糖	táng	米	
特色	tè sè	牛	
提前	tí qián	扌	
提问	tí wèn	扌	
题目	tí mù	页	
体会	tǐ huì	亻	
体现	tǐ xiàn	亻	
体验	tǐ yàn	亻	
天空	tiān kōng	大	
甜	tián	甘	
跳	tiào	足	
跳高	tiào gāo	足	
跳舞	tiào wǔ	足	
跳远	tiào yuǎn	足	
铁	Tiě	钅	
铁路	tiě lù	钅	
听力	tīng lì	口	
听众	tīng zhòng	口	
停止	tíng zhǐ	亻	
通常	tōng cháng	辶	
通信	tōng xìn	辶	
同意	tóng yì	口	
痛	tòng	疒	
痛苦	tòng kǔ	疒	
头脑	tóu nǎo	大	
突出	tū chū	穴	
突然	tū rán	穴	
图	tú	囗	
图画	tú huà	囗	
土	Tǔ	土	
团	tuán	囗	
团结	tuán jié	囗	
团体	tuán tǐ	囗	
推动	tuī dòng	扌	
推广	tuī guǎng	扌	
推进	tuī jìn	扌	
推开	tuī kāi	扌	
退	tuì	辶	
退出	tuì chū	辶	
退休	tuì xiū	辶	
外交	wài jiāo	夕	
外面	wài miàn	夕	
外文	wài wén	夕	
完美	wán měi	宀	
完善	wán shàn	宀	
完整	wán zhěng	宀	
玩具	wán jù	王	
往往	wǎng wǎng	彳	
危害	wēi hài	㔾	
危险	wēi xiǎn	㔾	
围	Wéi	囗	
伟大	wěi dà	亻	
卫生	wèi shēng	乛	
卫生间	wèi shēng jiān	乛	
为了	wèi le	丶	
温暖	wēn nuǎn	氵	
文化	wén huà	文	
文件	wén jiàn	文	
文明	wén míng	文	
文学	wén xué	文	
文章	wén zhāng	文	
文字	wén zì	文	
握手	wò shǒu	扌	
屋子	wū zi	尸	
武器	wǔ qì	止	
武术	wǔ shù	止	
舞台	wǔ tái	舛	
希望	xī wàng	巾	
系	xì	糸	
西部	xī bù	西	
下来	xià lai	一	
下面	xià miàn	一	
下去	xià qù	一	
先进	xiān jìn	儿	
显得	xiǎn de	日	
显然	xiǎn rán	日	
显示	xiǎn shì	日	
现场	xiàn chǎng	王	
现代	Xiàn dài	王	
现代化	xiàn dài huà	王	
现金	xiàn jīn	王	
现实	xiàn shí	王	
现象	xiàn xiàng	王	
线	xiàn	纟	
相比	xiāng bǐ	目	
相当	xiāng dāng	目	
相关	xiāng guān	目	
相互	xiāng hù	目	
相似	xiāng sì	目	
香	xiāng	香	
香蕉	xiāng jiāo	香	
消费	xiāo fèi	氵	
消失	xiāo shī	氵	
消息	xiāo xi	氵	
效果	xiào guǒ	攵	
写作	xiě zuò	冖	
心	xīn	心	
信封	xìn fēng	亻	
信任	xìn rèn	亻	
行李	xíng li	行	
形成	xíng chéng	彡	
形式	xíng shì	彡	
形象	xíng xiàng	彡	
形状	xíng zhuàng	彡	
幸福	xìng fú	干	
幸运	xìng yùn	干	
性	xìng	忄	
性别	xìng bié	忄	
性格	xìng gé	忄	
修	Xiū	亻	
修改	xiū gǎi	亻	
需求	xū qiú	雨	
需要	xū yào	雨	
宣布	xuān bù	宀	
宣传	xuān chuán	宀	
选手	xuǎn shǒu	辶	
学费	xué fèi	子	
血	xuè	血	
训练	xùn liàn	讠	
压	yā	厂	
压力	yā lì	厂	
烟	yān	火	
眼前	yǎn qián	目	
演	yǎn	氵	
演唱	yǎn chàng	氵	
演唱会	yǎn chàng huì	氵	
演出	yǎn chū	氵	
演员	yǎn yuán	氵	
羊	Yáng	羊	
阳光	yáng guāng	阝	
要是	yào shi	覀	
一方面	yī fāng miàn	一	
一切	yī qiè	一	
衣架	yī jià	衣	
已	yǐ	己	
以来	yǐ lái	人	
艺术	yì shù	艹	
意外	yì wài	心	
意义	yì yì	心	
因此	yīn cǐ	囗	
银	yín	钅	
银牌	yín pái	钅	
印象	yìn xiàng	卩	
应当	yīng dāng	广	
应用	yìng yòng	广	
迎接	yíng jiē	辶	
营养	yíng yǎng	艹	
赢	yíng	贝	
影视	yǐng shì	彡	
优点	yōu diǎn	亻	
优势	yōu shì	亻	
由	yóu	田	
由于	yóu yú	田	
邮件	yóu jiàn	阝	
邮票	yóu piào	阝	
邮箱	yóu xiāng	阝	
游	Yóu	氵	
游戏	yóu xì	氵	
游泳	yóu yǒng	氵	
有的是	yǒu de shì	月	
有利	yǒu lì	月	
有效	yǒu xiào	月	
预报	yù bào	页	
预防	yù fáng	页	
预计	yù jì	页	
预习	yù xí	页	
员	yuán	口	
员工	yuán gōng	口	
愿望	yuàn wàng	心	
约	yāo	纟	
运输	yùn shū	辶	
杂志	zá zhì	木	
早已	zǎo yǐ	日	
造	zào	辶	
造成	zào chéng	辶	
责任	zé rèn	贝	
增加	zēng jiā	土	
增长	zēng zhǎng	土	
展开	zhǎn kāi	尸	
张	Zhāng	弓	
长城	Cháng chéng	长	
长处	cháng chù	长	
长期	cháng qī	长	
照	zhào	灬	
者	zhě	耂	
真实	zhēn shí	目	
争	zhēng	亅	
争取	zhēng qǔ	亅	
整	zhěng	攵	
整个	zhěng gè	攵	
整理	zhěng lǐ	攵	
整齐	zhěng qí	攵	
整体	zhěng tǐ	攵	
整天	zhěng tiān	攵	
整整	zhěng zhěng	攵	
正式	zhèng shì	止	
证	zhèng	讠	
证件	zhèng jiàn	讠	
证据	zhèng jù	讠	
证明	zhèng míng	讠	
支	Zhī	支	
支持	zhī chí	支	
支付	zhī fù	支	
直	Zhí	目	
直播	zhí bō	目	
直到	zhí dào	目	
值	zhí	亻	
值得	zhí de	亻	
职工	zhí gōng	耳	
职业	zhí yè	耳	
只好	zhǐ hǎo	口	
只是	zhǐ shì	口	
只有	zhǐ yǒu	口	
指	zhǐ	扌	
指出	zhǐ chū	扌	
指导	zhǐ dǎo	扌	
至今	zhì jīn	至	
至少	zhì shǎo	至	
志愿	zhì yuàn	心	
志愿者	zhì yuàn zhě	心	
制定	zhì dìng	刂	
制度	zhì dù	刂	
制造	zhì zào	刂	
制作	zhì zuò	刂	
中部	zhōng bù	丨	
中华民族	Zhōng huá mín zú	丨	
终于	zhōng yú	纟	
钟	Zhōng	钅	
种	zhǒng	禾	
种子	zhǒng zi	禾	
重大	zhòng dà	里	
周围	zhōu wéi	口	
猪	zhū	犭	
主持	zhǔ chí	丶	
主动	zhǔ dòng	丶	
主任	zhǔ rèn	丶	
主意	zhǔ yi	丶	
主张	zhǔ zhāng	丶	
注意	zhù yì	氵	
祝	Zhù	礻	
抓	zhuā	扌	
抓住	zhuā zhù	扌	
专家	zhuān jiā	一	
专门	zhuān mén	一	
专题	zhuān tí	一	
专业	zhuān yè	一	
转	zhuǎi	车	
转变	zhuǎn biàn	车	
状况	zhuàng kuàng	犬	
状态	zhuàng tài	犬	
追	duī	辶	
准	zhǔn	冫	
资格	zī gé	贝	
资金	zī jīn	贝	
自从	zì cóng	自	
自动	zì dòng	自	
自觉	zì jué	自	
自然	zì rán	自	
自身	zì shēn	自	
自主	zì zhǔ	自	
子女	zǐ nǚ	子	
总	zǒng	心	
总结	zǒng jié	心	
总是	zǒng shì	心	
足够	zú gòu	足	
足球	zú qiú	足	
组合	zǔ hé	纟	
左右	zuǒ yòu	工	
作品	zuò pǐn	亻	
作者	zuò zhě	亻	
做客	zuò kè	亻	
''';

const hsk4Str = '''
阿姨	ā yí	阝	
矮	ǎi	矢	
矮小	ǎi xiǎo	矢	
爱国	ài guó	爫	
爱护	ài hù	爫	
安	Ān	宀	
安置	ān zhì	宀	
按时	àn shí	扌	
暗	àn	日	
暗示	àn shì	日	
巴士	bā shì	巳	
百货	bǎi huò	白	
摆	bǎi	扌	
摆动	bǎi dòng	扌	
摆脱	bǎi tuō	扌	
败	bài	贝	
办事	bàn shì	力	
包裹	bāo guǒ	勹	
包含	bāo hán	勹	
包括	bāo kuò	勹	
薄	Bó	艹	
宝	bǎo	宀	
宝宝	bǎo bao	宀	
宝贝	bǎo bèi	宀	
宝贵	bǎo guì	宀	
宝石	bǎo shí	宀	
保密	bǎo mì	亻	
保守	bǎo shǒu	亻	
抱	bào	扌	
背景	bèi jǐng	⺼	
倍	bèi	亻	
被迫	bèi pò	衤	
本科	běn kē	木	
笨	bèn	⺮	
比分	bǐ fēn	比	
毕业	bì yè	比	
毕业生	bì yè shēng	比	
避	bì	辶	
避免	bì miǎn	辶	
编	biān	纟	
辩论	biàn lùn	辛	
标志	biāo zhì	木	
表情	biǎo qíng	衣	
表扬	biǎo yáng	衣	
冰	bīng	冫	
冰箱	bīng xiāng	冫	
冰雪	bīng xuě	冫	
兵	bīng	八	
不管	bù guǎn	一	
不然	bù rán	一	
不要紧	bù yào jǐn	一	
不在乎	bù zài hu	一	
布置	bù zhì	巾	
步行	bù xíng	止	
擦	cā	扌	
材料	cái liào	木	
财产	cái chǎn	贝	
财富	cái fù	贝	
采访	cǎi fǎng	釆	
参考	cān kǎo	厶	
参与	cān yù	厶	
操场	cāo chǎng	扌	
操作	cāo zuò	扌	
测	cè	氵	
测量	cè liáng	氵	
测试	cè shì	氵	
曾	Zēng	曰	
茶叶	chá yè	艹	
产品	chǎn pǐn	亠	
常识	cháng shí	巾	
唱片	chàng piàn	口	
抄	chāo	扌	
抄写	chāo xiě	扌	
潮	cháo	氵	
潮流	cháo liú	氵	
潮湿	cháo shī	氵	
彻底	chè dǐ	彳	
沉	chén	氵	
沉默	chén mò	氵	
沉重	chén zhòng	氵	
称赞	chēng zàn	禾	
成人	chéng rén	戈	
承担	chéng dān	手	
承认	chéng rèn	手	
承受	chéng shòu	手	
诚实	chéng shí	讠	
诚信	chéng xìn	讠	
程序	chéng xù	禾	
吃惊	chī jīng	口	
迟到	chí dào	辶	
尺	chě	尸	
尺寸	chǐ cun	尸	
尺子	chǐ zi	尸	
充电	chōng diàn	儿	
充电器	chōng diàn qì	儿	
充分	chōng fèn	儿	
冲	chōng	冫	
虫子	chóng zi	虫	
抽	chōu	扌	
抽奖	chōu jiǎng	扌	
抽烟	chōu yān	扌	
出色	chū sè	凵	
出售	chū shòu	凵	
出席	chū xí	凵	
处	chǔ	夂	
处于	chǔ yú	夂	
穿上	chuān shang	穴	
传统	chuán tǒng	亻	
窗户	chuāng hu	穴	
窗台	chuāng tái	穴	
窗子	chuāng zi	穴	
春季	chūn jì	日	
纯	chún	纟	
纯净水	chún jìng shuǐ	纟	
词汇	cí huì	讠	
此	cǐ	止	
此外	cǐ wài	止	
刺	cī	刂	
刺激	cì jī	刂	
从此	cóng cǐ	人	
粗	cū	米	
粗心	cū xīn	米	
促进	cù jìn	亻	
促使	cù shǐ	亻	
促销	cù xiāo	亻	
措施	cuò shī	扌	
答案	dá àn	⺮	
打败	dǎ bài	扌	
打雷	dǎ léi	扌	
打扫	dǎ sǎo	扌	
打折	dǎ zhé	扌	
打针	dǎ zhēn	扌	
大巴	dà bā	大	
大多	dà duō	大	
大方	dà fāng	大	
大哥	dà gē	大	
大规模	dà guī mó	大	
大会	dà huì	大	
大姐	dà jiě	大	
大楼	dà lóu	大	
大陆	Dà lù	大	
大妈	dà mā	大	
大型	dà xíng	大	
大爷	dà yé	大	
大众	Dà zhòng	大	
代替	dài tì	亻	
待遇	dài yù	彳	
袋	dài	衣	
戴	Dài	戈	
单	Shàn	丷	
单纯	dān chún	丷	
单调	dān diào	丷	
单独	dān dú	丷	
担保	dān bǎo	扌	
担任	dān rèn	扌	
担心	dān xīn	扌	
淡	dàn	氵	
导游	dǎo yóu	寸	
导致	dǎo zhì	寸	
倒闭	dǎo bì	亻	
倒车	dǎo chē	亻	
地面	dì miàn	土	
地位	dì wèi	土	
地下	dì xià	土	
地址	dì zhǐ	土	
的确	dí què	白	
得意	dé yì	彳	
灯光	dēng guāng	火	
登	dēng	癶	
登记	dēng jì	癶	
登录	dēng lù	癶	
登山	dēng shān	癶	
敌人	dí rén	舌	
底	de	广	
典型	diǎn xíng	八	
点名	diǎn míng	灬	
电灯	diàn dēng	曰	
电动车	diàndòngchē	曰	
电梯	diàn tī	曰	
电源	diàn yuán	曰	
调皮	tiáo pí	讠	
顶	dǐng	页	
定	dìng	宀	
冬季	dōng jì	⺀	
动画片	dòng huà piàn	力	
动摇	dòng yáo	力	
豆腐	dòu fu	豆	
独立	dú lì	犭	
独特	dú tè	犭	
独自	dú zì	犭	
堵	dǔ	土	
堵车	dǔ chē	土	
肚子	dù zi	⺼	
度过	dù guò	广	
锻炼	duàn liàn	钅	
对比	duì bǐ	寸	
对付	duì fu	寸	
对于	duì yú	寸	
多次	duō cì	夕	
多年	duō nián	夕	
多样	duō yàng	夕	
多种	duō zhǒng	夕	
恶心	ě xīn	心	
儿童	ér tóng	儿	
而	ér	而	
而是	ér shì	而	
耳机	ěr jī	耳	
二手	èr shǒu	二	
发挥	fā huī	又	
发票	fā piào	又	
发烧	fā shāo	又	
法	Fǎ	氵	
法官	fǎ guān	氵	
法律	fǎ lǜ	氵	
法院	fǎ yuàn	氵	
翻	fān	羽	
翻译	fān yì	羽	
烦	fán	火	
反	fǎn	又	
反而	fǎn ér	又	
反映	fǎn yìng	又	
方	Fāng	方	
方案	fāng àn	方	
方针	fāng zhēn	方	
放松	fàng sōng	攵	
非	Fēi	非	
肥	féi	⺼	
分布	fēn bù	刀	
分散	fēn sàn	刀	
分手	fēn shǒu	刀	
分为	fēn wéi	刀	
分之	fēn zhī	刀	
纷纷	fēn fēn	纟	
奋斗	fèn dòu	大	
风格	fēng gé	风	
风景	fēng jǐng	风	
风俗	fēng sú	风	
封闭	fēng bì	寸	
否则	fǒu zé	口	
符号	fú hào	⺮	
符合	fú hé	⺮	
付出	fù chū	亻	
负担	fù dān	贝	
附近	fù jìn	阝	
复制	fù zhì	夊	
夫妇	fū fù	大	
夫妻	fū qī	大	
夫人	fū ren	大	
改善	gǎi shàn	攵	
改正	gǎi zhèng	攵	
盖	Gě	皿	
概括	gài kuò	木	
感兴趣	gǎn xìng qù	心	
高潮	gāo cháo	高	
高价	gāo jià	高	
高尚	gāo shàng	高	
高铁	gāo tiě	高	
格外	gé wài	木	
隔	gé	阝	
隔开	gé kāi	阝	
个别	gè bié	丨	
个体	gè tǐ	丨	
各个	gè gè	口	
根	gēn	木	
根据	gēn jù	木	
工程	gōng chéng	工	
公元	gōng yuán	八	
供应	gōng yìng	亻	
共	gòng	八	
构成	gòu chéng	木	
构造	gòu zào	木	
购买	gòu mǎi	贝	
购物	gòu wù	贝	
骨头	gǔ tou	骨	
固定	gù dìng	囗	
瓜	guā	瓜	
怪	guài	忄	
关闭	guān bì	丷	
关于	guān yú	丷	
官	Guān	宀	
官方	guān fāng	宀	
光临	guāng lín	儿	
光盘	guāng pán	儿	
逛	guàng	辶	
归	Guī	彐	
规律	guī lǜ	见	
规模	guī mó	见	
规则	guī zé	见	
果实	guǒ shí	木	
过分	guò fèn	辶	
海水	hǎi shuǐ	氵	
海鲜	hǎi xiān	氵	
含	hán	口	
含量	hán liàng	口	
含义	hán yì	口	
含有	hán yǒu	口	
寒假	hán jià	宀	
寒冷	hán lěng	宀	
航班	háng bān	舟	
航空	háng kōng	舟	
毫米	háo mǐ	毛	
毫升	háo shēng	毛	
好友	hǎo yǒu	女	
号码	hào mǎ	口	
合同	hé tong	口	
黑暗	hēi àn	黑	
红包	hóng bāo	纟	
后头	hòu tou	口	
厚	hòu	厂	
呼吸	hū xī	口	
忽视	hū shì	心	
户	hù	户	
护士	hù shi	扌	
划	huá	刂	
怀念	huái niàn	忄	
怀疑	huái yí	忄	
缓解	huǎn jiě	纟	
黄瓜	huáng guā	黄	
黄金	huáng jīn	黄	
回复	huí fù	囗	
汇	huì	氵	
汇报	huì bào	氵	
汇率	huì lǜ	氵	
会计	kuài jì	人	
婚礼	hūn lǐ	女	
伙	huǒ	亻	
伙伴	huǒ bàn	亻	
或许	huò xǔ	戈	
货	huò	贝	
获	huò	艹	
获得	huò dé	艹	
获奖	huò jiǎng	艹	
获取	huò qǔ	艹	
机构	jī gòu	木	
机遇	jī yù	木	
积累	jī lěi	禾	
激动	jī dòng	氵	
激烈	jī liè	氵	
及格	jí gé	又	
即将	jí jiāng	卩	
极	jí	木	
极其	jí qí	木	
急忙	jí máng	心	
集合	jí hé	隹	
几乎	jī hū	几	
记载	jì zǎi	讠	
纪律	jì lǜ	纟	
技巧	jì qiǎo	扌	
季	Jì	子	
季度	jì dù	子	
季节	jì jié	子	
既	jì	旡	
既然	jì rán	旡	
寄	jì	宀	
加班	jiā bān	力	
加入	jiā rù	力	
加油站	jiā yóu zhàn	力	
家务	jiā wù	宀	
假如	jiǎ rú	亻	
坚固	jiān gù	土	
减	jiǎn	冫	
减肥	jiǎn féi	冫	
减少	jiǎn shǎo	冫	
检测	jiǎn cè	木	
简历	jiǎn lì	⺮	
健身	jiàn shēn	亻	
渐渐	jiàn jiàn	氵	
江	Jiāng	氵	
讲究	jiǎng jiu	讠	
讲座	jiǎng zuò	讠	
奖	jiǎng	大	
奖金	jiǎng jīn	大	
奖学金	jiǎng xué jīn	大	
降	jiàng	阝	
降低	jiàng dī	阝	
降价	jiàng jià	阝	
降落	jiàng luò	阝	
降温	jiàng wēn	阝	
交换	jiāo huàn	亠	
交际	jiāo jì	亠	
角色	jué sè	角	
教授	jiào shòu	攵	
教训	jiào xun	攵	
阶段	jiē duàn	阝	
街道	jiē dào	行	
节省	jié shěng	艹	
结	jiē	纟	
结构	jié gòu	纟	
结论	jié lùn	纟	
解释	jiě shì	角	
姐妹	jiě mèi	女	
尽快	jǐn kuài	尸	
尽力	jìn lì	尸	
紧密	jǐn mì	糸	
近代	jìn dài	辶	
进口	jìn kǒu	辶	
禁止	jìn zhǐ	示	
经典	jīng diǎn	纟	
精力	jīng lì	米	
竟然	jìng rán	立	
镜头	jìng tóu	钅	
镜子	jìng zi	钅	
究竟	jiū jìng	穴	
酒吧	jiǔ bā	酉	
居民	jū mín	户	
居住	jū zhù	户	
局	jú	尸	
巨大	jù dà	匚	
具备	jù bèi	八	
距离	jù lí	足	
聚	jù	耳	
聚会	jù huì	耳	
卷	juǎn	㔾	
开花	kāi huā	廾	
开水	kāi shuǐ	廾	
看不起	kàn bu qǐ	目	
看来	kàn lai	目	
看望	kàn wàng	目	
考察	kǎo chá	耂	
考虑	kǎo lǜ	耂	
棵	kē	木	
可见	kě jiàn	口	
空间	kōng jiān	穴	
口袋	kǒu dài	口	
口语	kǒu yǔ	口	
苦	kǔ	艹	
快递	kuài dì	忄	
宽	Kuān	宀	
宽广	kuān guǎng	宀	
矿泉水	kuàng quán shuǐ	石	
扩大	kuò dà	扌	
扩展	kuò zhǎn	扌	
括号	kuò hào	扌	
垃圾	lā jī	土	
拉开	lā kāi	扌	
辣	là	辛	
来不及	lái bu jí	木	
来得及	lái de jí	木	
来源	lái yuán	木	
老公	lǎo gōng	老	
老家	lǎo jiā	老	
老婆	lǎo pó	老	
老实	lǎo shi	老	
乐趣	lè qù	丿	
了不起	liǎo bu qǐ	亅	
了解	liǎo jiě	亅	
泪	lèi	氵	
泪水	lèi shuǐ	氵	
类型	lèi xíng	大	
冷静	lěng jìng	冫	
厘米	lí mǐ	厂	
离不开	lí bu kāi	禸	
力气	lì qi	力	
历史	lì shǐ	厂	
立即	lì jí	立	
利息	lì xī	刂	
利益	lì yì	刂	
俩	liǎ	亻	
良好	liáng hǎo	艮	
粮食	liáng shi	米	
两边	liǎng bian	一	
量	liáng	里	
疗养	liáo yǎng	疒	
列	liè	刂	
列车	liè chē	刂	
列入	liè rù	刂	
列为	liè wéi	刂	
临时	lín shí	丨	
零食	líng shí	雨	
流传	liú chuán	氵	
楼梯	lóu tī	木	
陆地	lù dì	阝	
陆续	lù xù	阝	
录取	lù qǔ	彐	
律师	lǜ shī	彳	
率先	shuài xiān	玄	
轮	lún	车	
轮船	lún chuán	车	
轮椅	lún yǐ	车	
轮子	lún zi	车	
论文	lùn wén	讠	
落	là	艹	
毛巾	máo jīn	毛	
毛衣	máo yī	毛	
帽子	mào zi	巾	
没错	méi cuò	氵	
没法儿	méifǎr5	氵	
没想到	méi xiǎng dào	氵	
美金	Měi jīn	羊	
美女	měi nǚ	羊	
梦	mèng	木	
梦见	mèng jiàn	木	
梦想	mèng xiǎng	木	
秘密	mì mì	禾	
秘书	mì shū	禾	
密	Mì	宀	
密码	mì mǎ	宀	
密切	mì qiè	宀	
免费	miǎn fèi	儿	
面临	miàn lín	面	
面试	miàn shì	面	
描述	miáo shù	扌	
描写	miáo xiě	扌	
名牌儿	míngpáir5	口	
名片	míng piàn	口	
名人	míng rén	口	
摸	mō	扌	
模特儿	mó tè r	木	
模型	mó xíng	木	
末	mò	木	
默默	mò mò	黑	
哪怕	nǎ pà	口	
男女	nán nǚ	田	
男士	nán shì	田	
难免	nán miǎn	又	
脑袋	nǎo dai	⺼	
闹	nào	门	
闹钟	nào zhōng	门	
内部	nèi bù	入	
内科	nèi kē	入	
能干	néng gàn	⺼	
宁静	níng jìng	宀	
浓	nóng	氵	
女士	nǚ shì	女	
暖气	nuǎn qì	日	
拍照	pāi zhào	扌	
排列	pái liè	扌	
牌	pái	片	
盘	pán	皿	
盘子	pán zi	皿	
胖子	pàng zi	⺼	
培训	péi xùn	土	
培训班	péi xùn bān	土	
培养	péi yǎng	土	
培育	péi yù	土	
批	pī	扌	
片面	piàn miàn	片	
品质	pǐn zhì	口	
平方	píng fāng	广	
平静	píng jìng	广	
平均	píng jūn	广	
平稳	píng wěn	广	
迫切	pò qiè	辶	
破产	pò chǎn	石	
妻子	qī zǐ	女	
期待	qī dài	月	
期间	qī jiān	月	
期末	qī mò	月	
期限	qī xiàn	月	
期中	qī zhōng	月	
其余	qí yú	八	
企业	qǐ yè	人	
气球	qì qiú	气	
汽水	qì shuǐ	氵	
汽油	qì yóu	氵	
器官	qì guān	口	
前头	qián tou	刂	
前途	qián tú	刂	
浅	jiān	氵	
巧克力	qiǎo kè lì	工	
切	qiē	刀	
亲爱	qīn ài	立	
亲密	qīn mì	立	
青春	qīng chūn	青	
轻松	qīng sōng	车	
轻易	qīng yì	车	
清醒	qīng xǐng	氵	
情景	qíng jǐng	忄	
穷	qióng	穴	
穷人	qióng rén	穴	
秋季	qiū jì	禾	
趋势	qū shì	走	
圈	juān	囗	
权利	quán lì	木	
却	què	卩	
确认	què rèn	石	
然而	rán ér	灬	
燃料	rán liào	火	
燃烧	rán shāo	火	
热闹	rè nao	灬	
热心	rè xīn	灬	
人家	rén jiā	人	
日记	rì jì	日	
日历	rì lì	日	
如今	rú jīn	女	
弱	ruò	弓	
伞	sǎn	人	
散	sǎn	攵	
扫	sǎo	扌	
色	sè	色	
色彩	sè cǎi	色	
晒	shài	日	
闪	Shǎn	门	
闪电	shǎn diàn	门	
善良	shàn liáng	口	
善于	shàn yú	口	
伤害	shāng hài	亻	
商务	shāng wù	口	
赏	shǎng	贝	
上个月	shàng gè yuè	一	
上楼	shàng lóu	一	
上门	shàng mén	一	
烧	shāo	火	
设施	shè shī	讠	
设置	shè zhì	讠	
申请	shēn qǐng	田	
身材	shēn cái	身	
身份	shēn fèn	身	
身高	shēn gāo	身	
深厚	shēn hòu	氵	
甚至	shèn zhì	甘	
神话	shén huà	礻	
神秘	shén mì	礻	
失败	shī bài	大	
失望	shī wàng	大	
失业	shī yè	大	
诗	Shī	讠	
诗人	shī rén	讠	
湿	shī	氵	
实施	shí shī	宀	
实用	shí yòng	宀	
食堂	shí táng	食	
使劲	shǐ jìn	亻	
士兵	shì bīng	士	
市区	shì qū	巾	
似的	shì de	亻	
似乎	sì hū	亻	
事物	shì wù	亅	
事先	shì xiān	亅	
试卷	shì juàn	讠	
是否	shì fǒu	日	
收回	shōu huí	攵	
收获	shōu huò	攵	
收益	shōu yì	攵	
手工	shǒu gōng	手	
手里	shǒu lǐ	手	
手术	shǒu shù	手	
手套	shǒu tào	手	
守	shǒu	宀	
首	shǒu	首	
受不了	shòu bù liǎo	又	
售货员	shòu huò yuán	口	
叔叔	shū shu	又	
舒适	shū shì	舌	
熟练	shú liàn	灬	
暑假	shǔ jià	日	
树林	Shù lín	木	
树叶	shù yè	木	
数据	shù jù	攵	
数码	shù mǎ	攵	
刷	shuā	刂	
刷牙	shuā yá	刂	
刷子	shuā zi	刂	
帅	Shuài	巾	
帅哥	shuài gē	巾	
睡着	shuì zháo	目	
顺序	shùn xù	页	
说不定	shuō bu dìng	讠	
说服	shuō fú	讠	
思考	sī kǎo	心	
松	Sōng	木	
松树	sōng shù	木	
塑料	sù liào	土	
塑料袋	sù liào dài	土	
酸	suān	酉	
酸奶	suān nǎi	酉	
随手	suí shǒu	阝	
孙女	sūn nǚ	子	
孙子	Sūn zǐ	子	
缩短	suō duǎn	纟	
缩小	suō xiǎo	纟	
台阶	tái jiē	口	
台上	tái shàng	口	
躺	tǎng	身	
套餐	tào cān	大	
特价	tè jià	牛	
特殊	tè shū	牛	
特征	tè zhēng	牛	
提供	tí gōng	扌	
提醒	tí xǐng	扌	
体操	tǐ cāo	亻	
体检	tǐ jiǎn	亻	
体重	tǐ zhòng	亻	
替	tì	曰	
替代	tì dài	曰	
天真	tiān zhēn	大	
填	tián	土	
填空	tián kòng	土	
挑	tiāo	扌	
挑选	tiāo xuǎn	扌	
挑战	tiǎo zhàn	扌	
贴	tiē	贝	
停下	tíng xià	亻	
通知书	tōng zhī shū	辶	
同情	tóng qíng	口	
童话	tóng huà	立	
童年	tóng nián	立	
统计	tǒng jì	纟	
统一	tǒng yī	纟	
痛快	tòng kuài	疒	
投	tóu	扌	
投入	tóu rù	扌	
投诉	tóu sù	扌	
投资	tóu zī	扌	
透	tòu	辶	
透明	tòu míng	辶	
图案	tú àn	囗	
途中	tú zhōng	辶	
土地	tǔ dì	土	
推迟	tuī chí	扌	
推销	tuī xiāo	扌	
脱	tuō	⺼	
袜子	wà zi	衤	
外汇	wài huì	夕	
外交官	wài jiāo guān	夕	
外套	wài tào	夕	
弯	wān	弓	
晚点	wǎn diǎn	日	
万一	wàn yī	一	
王	Wáng	王	
网络	Wǎng luò	网	
网址	wǎng zhǐ	网	
微笑	wēi xiào	彳	
微信	Wēi xìn	彳	
围巾	wéi jīn	囗	
维持	wéi chí	纟	
维护	wéi hù	纟	
维修	wéi xiū	纟	
尾巴	wěi ba	尸	
未必	wèi bì	木	
未来	wèi lái	木	
位于	wèi yú	亻	
位置	wèi zhi	亻	
味儿	wèi r	口	
稳	wěn	禾	
稳定	wěn dìng	禾	
问候	wèn hòu	门	
无	wú	无	
无法	wú fǎ	无	
无聊	wú liáo	无	
无论	wú lùn	无	
无数	wú shù	无	
无所谓	wú suǒ wèi	无	
无限	wú xiàn	无	
五颜六色	wǔ yán liù sè	二	
误会	wù huì	讠	
吸	xī	口	
吸管	xī guǎn	口	
吸收	xī shōu	口	
吸烟	xī yān	口	
吸引	xī yǐn	口	
喜爱	xǐ ài	口	
系列	xì liè	糸	
系统	xì tǒng	糸	
细	xì	纟	
细节	xì jié	纟	
细致	xì zhì	纟	
西瓜	xī guā	西	
下个月	xià gè yuè	一	
下降	xià jiàng	一	
下楼	xià lóu	一	
下载	xià zǎi	一	
夏季	xià jì	夊	
鲜	xiǎn	鱼	
鲜花	xiān huā	鱼	
鲜明	xiān míng	鱼	
咸	Xián	口	
显著	xiǎn zhù	日	
县	xiàn	厶	
限制	xiàn zhì	阝	
相处	xiāng chǔ	目	
相反	xiāng fǎn	目	
相片	xiàng piàn	目	
箱	xiāng	⺮	
箱子	xiāng zi	⺮	
想念	xiǎng niàn	心	
想象	xiǎng xiàng	心	
项	Xiàng	页	
项目	xiàng mù	页	
消化	xiāo huà	氵	
销售	xiāo shòu	钅	
小吃	xiǎo chī	小	
小伙子	xiǎo huǒ zi	小	
小型	xiǎo xíng	小	
效率	xiào lǜ	攵	
些	xiē	二	
心理	xīn lǐ	心	
新郎	xīn láng	斤	
新娘	xīn niáng	斤	
新鲜	xīn xiān	斤	
新型	xīn xíng	斤	
行业	háng yè	行	
形容	xíng róng	彡	
形势	xíng shì	彡	
型	xíng	土	
型号	xíng hào	土	
醒	xǐng	酉	
兴奋	xīng fèn	八	
兴趣	xìng qù	八	
性质	xìng zhì	忄	
兄弟	xiōng dì	儿	
胸部	xiōng bù	⺼	
修理	xiū lǐ	亻	
选择	xuǎn zé	辶	
学分	xué fēn	子	
学年	xué nián	子	
学时	xué shí	子	
学术	xué shù	子	
学问	xué wèn	子	
寻找	xún zhǎo	彐	
迅速	xùn sù	辶	
牙	yá	牙	
牙刷	yá shuā	牙	
亚运会	Yà yùn huì	一	
呀	ya	口	
延期	yán qī	廴	
延续	yán xù	廴	
延长	Yán cháng	廴	
严	Yán	一	
严格	yán gé	一	
严重	yán zhòng	一	
研究	yán jiū	石	
研究生	yán jiū shēng	石	
研制	yán zhì	石	
盐	yán	皿	
眼镜	yǎn jìng	目	
眼泪	yǎn lèi	目	
眼里	yǎnli	目	
演讲	yǎn jiǎng	氵	
阳台	yáng tái	阝	
养成	yǎng chéng	丷	
腰	yāo	⺼	
摇	Yáo	扌	
药物	yào wù	艹	
业余	yè yú	一	
叶子	yè zi	口	
一般来说	yī bān lái shuō	一	
一律	yī lǜ	一	
一再	yī zài	一	
一致	yī zhì	一	
医疗	yī liáo	匸	
医学	yī xué	匸	
依靠	yī kào	亻	
依然	yī rán	亻	
移	yí	禾	
移动	yí dòng	禾	
移民	yí mín	禾	
遗产	yí chǎn	辶	
遗传	yí chuán	辶	
疑问	yí wèn	疋	
以及	yǐ jí	人	
以内	yǐ nèi	人	
义务	yì wù	丿	
议论	yì lùn	讠	
引	yǐn	弓	
引导	yǐn dǎo	弓	
引进	yǐn jìn	弓	
引起	yǐn qǐ	弓	
应	Yīng	广	
英勇	yīng yǒng	艹	
营业	yíng yè	艹	
赢得	yíng dé	贝	
影子	yǐng zi	彡	
勇敢	yǒng gǎn	力	
勇气	yǒng qì	力	
用途	yòng tú	用	
优良	yōu liáng	亻	
优美	yōu měi	亻	
优秀	yōu xiù	亻	
邮局	yóu jú	阝	
有劲儿	yǒujìnr5	月	
有趣	yǒu qù	月	
有限	yǒu xiàn	月	
幼儿园	yòu ér yuán	幺	
于是	yú shì	二	
语法	yǔ fǎ	讠	
语音	yǔ yīn	讠	
玉	yù	玉	
玉米	yù mǐ	玉	
预测	yù cè	页	
预订	yù dìng	页	
遇	Yù	辶	
遇到	yù dào	辶	
遇见	yù jiàn	辶	
原料	yuán liào	厂	
原则	yuán zé	厂	
圆	yuán	囗	
圆满	yuán mǎn	囗	
约会	yuē huì	纟	
月底	yuè dǐ	月	
阅读	yuè dú	门	
运动会	yùn dòng huì	辶	
运动员	yùn dòng yuán	辶	
运气	yùn qi	辶	
运用	yùn yòng	辶	
再三	zài sān	冂	
在乎	zài hu	土	
在于	zài yú	土	
赞成	zàn chéng	贝	
赞赏	zàn shǎng	贝	
赞助	zàn zhù	贝	
造型	zào xíng	辶	
战斗	zhàn dòu	戈	
战胜	zhàn shèng	戈	
战士	zhàn shì	戈	
战争	zhàn zhēng	戈	
长途	cháng tú	长	
丈夫	zhàng fu	一	
招呼	zhāo hu	扌	
召开	zhào kāi	口	
折	shé	扌	
着火	zháo huǒ	目	
着急	zháo jí	目	
著名	zhù míng	艹	
著作	zhù zuò	艹	
针	zhēn	钅	
针对	zhēn duì	钅	
阵	zhèn	阝	
争论	zhēng lùn	亅	
征服	zhēng fú	彳	
征求	zhēng qiú	彳	
政府	zhèng fǔ	攵	
政治	zhèng zhì	攵	
之后	zhī hòu	丿	
之间	zhī jiān	丿	
之前	zhī qián	丿	
之一	zhī yī	丿	
植物	zhí wù	木	
指挥	zhǐ huī	扌	
制订	zhì dìng	刂	
治	zhì	氵	
治疗	zhì liáo	氵	
质量	zhì liàng	厂	
智力	zhì lì	日	
智能	zhì néng	日	
中奖	zhòng jiǎng	丨	
中介	zhōng jiè	丨	
种类	zhǒng lèi	禾	
种植	zhòng zhí	禾	
重量	zhòng liàng	里	
逐步	zhú bù	辶	
逐渐	zhú jiàn	辶	
主题	zhǔ tí	丶	
主席	zhǔ xí	丶	
祝福	zhù fú	礻	
抓紧	zhuā jǐn	扌	
专心	zhuān xīn	一	
转动	zhuǎn dòng	车	
转告	zhuǎn gào	车	
转身	zhuǎn shēn	车	
转弯	zhuǎn wān	车	
转移	zhuǎn yí	车	
装修	zhuāng xiū	衣	
装置	zhuāng zhì	衣	
追求	zhuī qiú	辶	
准时	zhǔn shí	冫	
资料	zī liào	贝	
资源	Zī yuán	贝	
字母	zì mǔ	子	
自	zì	自	
自信	zì xìn	自	
综合	zōng hé	纟	
总共	zǒng gòng	心	
总理	zǒng lǐ	心	
总统	zǒng tǒng	心	
总之	zǒng zhī	心	
阻止	zǔ zhǐ	阝	
嘴巴	zuǐ ba	口	
最初	zuì chū	曰	
作出	zuò chū	亻	
作为	zuò wéi	亻	
做梦	zuò mèng	亻	
''';

const hsk5Str = '''
安慰	ān wèi	宀	
岸	àn	山	
岸上	àn shàng	山	
按摩	àn mó	扌	
拔	bá	扌	
白酒	bái jiǔ	白	
拜访	bài fǎng	手	
版	bǎn	片	
扮演	bàn yǎn	扌	
棒	bàng	木	
包围	bāo wéi	勹	
包装	bāo zhuāng	勹	
薄弱	bó ruò	艹	
保卫	bǎo wèi	亻	
保养	bǎo yǎng	亻	
报答	bào dá	扌	
报警	bào jǐng	扌	
抱怨	bào yuàn	扌	
悲剧	bēi jù	心	
悲伤	bēi shāng	心	
北极	běi jí	匕	
背包	bēi bāo	⺼	
被动	bèi dòng	衤	
辈	bèi	非	
本人	běn rén	木	
鼻子	bí zi	鼻	
比方	bǐ fang	比	
比重	bǐ zhòng	比	
彼此	bǐ cǐ	彳	
必	bì	心	
必需	bì xū	心	
毕竟	bì jìng	比	
闭幕	bì mù	门	
闭幕式	bì mù shì	门	
边境	biān jìng	辶	
编辑	biān jí	纟	
变动	biàn dòng	又	
便利	biàn lì	亻	
便条	biàn tiáo	亻	
便于	biàn yú	亻	
宾馆	bīn guǎn	宀	
饼	bǐng	饣	
饼干	bǐng gān	饣	
病毒	bìng dú	疒	
玻璃	bō li	王	
博客	bó kè	十	
博览会	bó lǎn huì	十	
博士	bó shì	十	
博物馆	bó wù guǎn	十	
补偿	bǔ cháng	衤	
补贴	bǔ tiē	衤	
不曾	bù céng	一	
不得了	bù dé liǎo	一	
不敢当	bù gǎn dāng	一	
不顾	bù gù	一	
不利	bù lì	一	
不良	bù liáng	一	
不免	bù miǎn	一	
不耐烦	bù nài fán	一	
不能不	bù néng bù	一	
不时	bù shí	一	
不停	bù tíng	一	
不幸	bù xìng	一	
不许	bù xǔ	一	
不易	bù yì	一	
不止	bù zhǐ	一	
不足	bù zú	一	
部位	bù wèi	阝	
猜	cāi	犭	
猜测	cāi cè	犭	
裁判	cái pàn	衣	
采购	cǎi gòu	釆	
彩票	cǎi piào	彡	
餐馆	cān guǎn	食	
餐厅	cān tīng	食	
餐饮	cān yǐn	食	
草原	cǎo yuán	艹	
册	cè	冂	
层次	céng cì	尸	
叉	chā	又	
叉子	chā zi	又	
插	chā	扌	
查询	chá xún	木	
差别	chā bié	工	
差点儿	chà diǎn r	工	
差距	chā jù	工	
差一点儿	chà yī diǎn r	工	
拆	chāi	扌	
拆除	chāi chú	扌	
产业	chǎn yè	亠	
肠	cháng	⺼	
尝	cháng	⺌	
尝试	cháng shì	⺌	
厂长	chǎng zhǎng	厂	
场面	chǎng miàn	土	
倡导	chàng dǎo	亻	
超越	chāo yuè	走	
车主	chē zhǔ	车	
称号	chēng hào	禾	
成本	chéng běn	戈	
成交	chéng jiāo	戈	
成效	chéng xiào	戈	
成语	chéng yǔ	戈	
承办	chéng bàn	手	
城里	chénglǐ	土	
乘	Chéng	丿	
乘车	chéng chē	丿	
乘客	chéng kè	丿	
乘坐	chéng zuò	丿	
吃力	chī lì	口	
池子	chí zi	氵	
迟	Chí	辶	
充足	chōng zú	儿	
冲动	chōng dòng	冫	
冲突	chōng tū	冫	
愁	chóu	心	
丑	Chǒu	一	
臭	chòu	自	
出版	chū bǎn	凵	
出差	chū chāi	凵	
出汗	chū hàn	凵	
出于	chū yú	凵	
初期	chū qī	刀	
除非	chú fēi	阝	
除夕	Chú xī	阝	
厨房	chú fáng	厂	
处罚	chǔ fá	夂	
处分	chǔ fèn	夂	
处在	chǔ zài	夂	
传达	chuán dá	亻	
传递	chuán dì	亻	
传真	chuán zhēn	亻	
窗帘	chuāng lián	穴	
闯	chuǎng	门	
创立	chuàng lì	刂	
辞典	cí diǎn	舌	
辞职	cí zhí	舌	
此后	cǐ hòu	止	
此刻	cǐ kè	止	
此时	cǐ shí	止	
聪明	cōng ming	耳	
从而	cóng ér	人	
从中	cóng zhōng	人	
脆	cuì	⺼	
存款	cún kuǎn	子	
寸	cùn	寸	
达成	dá chéng	辶	
答	dā	⺮	
答复	dá fù	⺮	
打扮	dǎ ban	扌	
打包	dǎ bāo	扌	
打击	dǎ jī	扌	
打架	dǎ jià	扌	
打扰	dǎ rǎo	扌	
大胆	dà dǎn	大	
大都	Dà dū	大	
大纲	dà gāng	大	
大伙儿	dà huǒ r	大	
大奖赛	dà jiǎng sài	大	
大脑	dà nǎo	大	
大事	dà shì	大	
大厅	dà tīng	大	
大象	dà xiàng	大	
大熊猫	dà xióng māo	大	
大于	dà yú	大	
大致	dà zhì	大	
呆	dāi	口	
代价	dài jià	亻	
代理	dài lǐ	亻	
带有	dài yǒu	巾	
待	dāi	彳	
贷款	dài kuǎn	贝	
单一	dān yī	丷	
胆	dǎn	⺼	
胆小	dǎn xiǎo	⺼	
弹	dàn	弓	
蛋糕	dàn gāo	虫	
当场	dāng chǎng	⺌	
当代	dāng dài	⺌	
当年	dāng nián	⺌	
当前	dāng qián	⺌	
当选	dāng xuǎn	⺌	
挡	dǎng	扌	
到来	dào lái	刂	
倒是	dào shi	亻	
道德	dào dé	辶	
地带	dì dài	土	
地形	dì xíng	土	
地震	dì zhèn	土	
得了	dé le	彳	
得以	dé yǐ	彳	
等候	děng hòu	⺮	
等级	děng jí	⺮	
低于	dī yú	亻	
递	dì	辶	
递给	dì gěi	辶	
典礼	diǎn lǐ	八	
点燃	diǎn rán	灬	
电池	diàn chí	曰	
电饭锅	diàn fàn guō	曰	
电子版	diàn zǐ bǎn	曰	
调动	diào dòng	讠	
调节	tiáo jié	讠	
调解	tiáo jiě	讠	
丢	diū	一	
动机	dòng jī	力	
动手	dòng shǒu	力	
动态	dòng tài	力	
动员	dòng yuán	力	
冻	dòng	冫	
洞	dòng	氵	
豆制品	dòu zhì pǐn	豆	
毒	dú	母	
堆	duī	土	
对立	duì lì	寸	
对应	duì yìng	寸	
吨	dūn	口	
躲	duǒ	身	
朵	duǒ	木	
儿女	ér nǚ	儿	
耳朵	ěr duo	耳	
二维码	èr wéi mǎ	二	
发布	fā bù	又	
发觉	fā jué	又	
发射	fā shè	又	
发行	fā xíng	又	
罚	fá	罒	
罚款	fá kuǎn	罒	
法规	fǎ guī	氵	
法制	fǎ zhì	氵	
繁荣	fán róng	糸	
返回	fǎn huí	辶	
防治	fáng zhì	阝	
放大	fàng dà	攵	
放弃	fàng qì	攵	
分成	fēn chéng	刀	
分解	fēn jiě	刀	
分类	fēn lèi	刀	
分离	fēn lí	刀	
分析	fēn xī	刀	
分享	fēn xiǎng	刀	
丰收	fēng shōu	丨	
风度	fēng dù	风	
风光	fēng guāng	风	
疯	fēng	疒	
疯狂	fēng kuáng	疒	
扶	fú	扌	
服从	fú cóng	月	
幅	fú	巾	
幅度	fú dù	巾	
福利	fú lì	礻	
辅助	fǔ zhù	车	
负责人	fù zé rén	贝	
附件	fù jiàn	阝	
改革	gǎi gé	攵	
感想	gǎn xiǎng	心	
干脆	gān cuì	十	
干扰	gān rǎo	十	
干预	gān yù	十	
钢笔	gāng bǐ	钅	
钢琴	gāng qín	钅	
高大	gāo dà	高	
高度	gāo dù	高	
高跟鞋	gāo gēn xié	高	
高温	gāo wēn	高	
高于	gāo yú	高	
高原	gāo yuán	高	
搞	gǎo	扌	
搞好	gǎo hǎo	扌	
歌曲	gē qǔ	欠	
隔壁	gé bì	阝	
个儿	gè r	丨	
跟前	gēn qián	足	
跟随	gēn suí	足	
更换	gēng huàn	曰	
更新	gēng xīn	曰	
工艺	gōng yì	工	
工艺品	gōng yì pǐn	工	
工作日	gōng zuò rì	工	
公告	gōng gào	八	
公认	gōng rèn	八	
公式	gōng shì	八	
公正	gōng zhèng	八	
共计	gòng jì	八	
共享	gòng xiǎng	八	
沟	gōu	氵	
沟通	gōu tōng	氵	
估计	gū jì	亻	
古老	gǔ lǎo	口	
鼓	gǔ	鼓	
鼓励	gǔ lì	鼓	
鼓掌	gǔ zhǎng	鼓	
顾问	gù wèn	页	
关怀	guān huái	丷	
关键	guān jiàn	丷	
冠军	guàn jūn	冖	
光荣	guāng róng	儿	
光线	guāng xiàn	儿	
广	yǎn	广	
广泛	guǎng fàn	广	
规划	guī huà	见	
鬼	guǐ	鬼	
柜子	guì zi	木	
滚	gǔn	氵	
锅	guō	钅	
国籍	guó jí	囗	
国民	guó mín	囗	
过度	guò dù	辶	
过敏	guò mǐn	辶	
过于	guò yú	辶	
咳	hāi	口	
害	hài	宀	
汗	hán	氵	
好运	hǎo yùn	女	
号召	hào zhào	口	
合并	hé bìng	口	
合成	hé chéng	口	
盒	hé	皿	
盒饭	hé fàn	皿	
盒子	hé zi	皿	
贺卡	hè kǎ	贝	
恨	hèn	忄	
猴	hóu	犭	
后悔	hòu huǐ	口	
胡同儿	hútòngr5	⺼	
胡子	hú zi	⺼	
虎	hǔ	虎	
华语	Huá yǔ	十	
滑	Huá	氵	
化石	huà shí	匕	
划分	huà fēn	刂	
画面	huà miàn	田	
环节	huán jié	王	
慌	huāng	忄	
慌忙	huāng máng	忄	
灰色	huī sè	火	
恢复	huī fù	忄	
回报	huí bào	囗	
回避	huí bì	囗	
回顾	huí gù	囗	
回收	huí shōu	囗	
回头	huí tóu	囗	
回信	huí xìn	囗	
回忆	huí yì	囗	
汇款	huì kuǎn	氵	
会谈	huì tán	人	
活力	huó lì	氵	
活泼	huó po	氵	
火柴	huǒ chái	火	
火腿	huǒ tuǐ	火	
火灾	huǒ zāi	火	
或是	huò shì	戈	
机器人	jī qì rén	木	
机制	jī zhì	木	
肌肉	jī ròu	⺼	
基地	jī dì	土	
基金	jī jīn	土	
即使	jí shǐ	卩	
集团	jí tuán	隹	
挤	jǐ	扌	
记忆	jì yì	讠	
技能	jì néng	扌	
继承	jì chéng	纟	
加热	jiā rè	力	
加上	jiā shàng	力	
加速	jiā sù	力	
加以	jiā yǐ	力	
夹	jiā	一	
甲	jiǎ	田	
价	jià	亻	
驾驶	jià shǐ	马	
驾照	jià zhào	马	
坚定	jiān dìng	土	
间接	jiàn jiē	门	
肩	jiān	⺼	
艰苦	jiān kǔ	又	
艰难	jiān nán	又	
减轻	jiǎn qīng	冫	
剪	Jiǎn	刀	
剪刀	jiǎn dāo	刀	
剪子	jiǎn zi	刀	
检验	jiǎn yàn	木	
建造	jiàn zào	廴	
建筑	jiàn zhù	廴	
健全	jiàn quán	亻	
键	jiàn	钅	
键盘	jiàn pán	钅	
将	jiāng	丬	
将要	jiāng yào	丬	
奖励	jiǎng lì	大	
交代	jiāo dài	亠	
郊区	jiāo qū	阝	
胶带	jiāo dài	⺼	
胶水	jiāo shuǐ	⺼	
脚步	jiǎo bù	⺼	
接触	jiē chù	扌	
接连	jiē lián	扌	
解除	jiě chú	角	
解放	jiě fàng	角	
戒	jiè	戈	
届	jiè	尸	
今日	jīn rì	人	
尽管	jǐn guǎn	尸	
尽可能	jǐn kě néng	尸	
紧紧	jǐn jǐn	糸	
近来	jìn lái	辶	
进化	jìn huà	辶	
经费	jīng fèi	纟	
景象	jǐng xiàng	日	
警告	jǐng gào	言	
竞赛	jìng sài	立	
竞争	jìng zhēng	立	
酒鬼	jiǔ guǐ	酉	
救灾	jiù zāi	攵	
居然	jū rán	户	
局面	jú miàn	尸	
局长	jú zhǎng	尸	
举动	jǔ dòng	丶	
拒绝	jù jué	扌	
俱乐部	jù lè bù	亻	
剧本	jù běn	刂	
决不	jué bù	冫	
绝望	jué wàng	纟	
军人	jūn rén	车	
开幕	kāi mù	廾	
开幕式	kāi mù shì	廾	
看成	kàn chéng	目	
看出	kàn chū	目	
看待	kàn dài	目	
考核	kǎo hé	耂	
烤肉	kǎo ròu	火	
烤鸭	kǎo yā	火	
靠近	kào jìn	非	
颗	kē	页	
可	kě	口	
可怜	kě lián	口	
可惜	kě xī	口	
渴望	kě wàng	氵	
客户	kè hù	宀	
客气	kè qi	宀	
客厅	kè tīng	宀	
课题	kè tí	讠	
肯定	kěn dìng	⺼	
空中	kōng zhōng	穴	
控制	kòng zhì	扌	
口号	kǒu hào	口	
库	kù	广	
快活	kuài huo	忄	
宽度	kuān dù	宀	
狂	kuáng	犭	
亏	kuī	二	
困扰	kùn rǎo	囗	
来信	lái xìn	木	
烂	làn	火	
朗读	lǎng dú	月	
浪漫	làng màn	氵	
劳动	láo dòng	力	
梨	lí	木	
礼	Lǐ	礻	
礼拜	lǐ bài	礻	
礼貌	lǐ mào	礻	
厉害	lì hai	厂	
立	Lì	立	
立场	lì chǎng	立	
利润	lì rùn	刂	
例外	lì wài	亻	
连接	lián jiē	辶	
联络	lián luò	耳	
联想	Lián xiǎng	耳	
脸盆	liǎn pén	⺼	
脸色	liǎn sè	⺼	
恋爱	liàn ài	心	
两岸	liǎng àn	一	
邻居	lín jū	阝	
铃	líng	钅	
铃声	líng shēng	钅	
领带	lǐng dài	页	
令	líng	人	
流动	liú dòng	氵	
流通	liú tōng	氵	
漏	lòu	氵	
漏洞	lòu dòng	氵	
率领	shuài lǐng	玄	
逻辑	luó ji	辶	
落实	luò shí	艹	
码头	mǎ tóu	石	
骂	mà	口	
买卖	mǎi mài	大	
漫画	màn huà	氵	
漫长	màn cháng	氵	
毛笔	máo bǐ	毛	
矛盾	máo dùn	矛	
冒	Mào	冂	
贸易	mào yì	贝	
煤	méi	火	
煤气	méi qì	火	
门诊	mén zhěn	门	
迷人	mí rén	辶	
迷信	mí xìn	辶	
面貌	miàn mào	面	
面子	miàn zi	面	
秒	miǎo	禾	
敏感	mǐn gǎn	攵	
明亮	míng liàng	日	
明明	míng míng	日	
命令	mìng lìng	口	
模范	mó fàn	木	
模仿	mó fǎng	木	
模糊	mó hu	木	
模式	mó shì	木	
模样	mú yàng	木	
摩擦	mó cā	手	
摩托	mó tuō	手	
目光	mù guāng	目	
耐心	nài xīn	而	
男性	nán xìng	田	
南北	nán běi	十	
南极	nán jí	十	
难得	nán dé	又	
难以	nán yǐ	又	
脑子	nǎo zi	⺼	
内在	nèi zài	入	
能量	néng liàng	⺼	
年度	nián dù	干	
年龄	nián líng	干	
年前	nián qián	干	
牛仔裤	niú zǎi kù	牛	
农产品	nóng chǎn pǐn	冖	
女性	nǚ xìng	女	
暖	nuǎn	日	
偶尔	ǒu ěr	亻	
偶然	ǒu rán	亻	
偶像	ǒu xiàng	亻	
拍摄	pāi shè	扌	
排除	pái chú	扌	
旁	páng	方	
陪	péi	阝	
赔	péi	贝	
赔偿	péi cháng	贝	
配备	pèi bèi	酉	
配套	pèi tào	酉	
喷	pēn	口	
盆	pén	皿	
披	pī	扌	
皮肤	pí fū	皮	
皮鞋	pí xié	皮	
脾气	pí qi	⺼	
匹	pī	匸	
骗	piàn	马	
骗子	piàn zi	马	
拼	pīn	扌	
频道	pín dào	页	
频繁	pín fán	页	
品	pǐn	口	
品种	pǐn zhǒng	口	
平坦	píng tǎn	广	
平原	píng yuán	广	
评估	píng gū	讠	
评论	píng lùn	讠	
凭	píng	几	
泼	pō	氵	
葡萄	pú tao	艹	
葡萄酒	pú tao jiǔ	艹	
期望	qī wàng	月	
齐全	qí quán	齐	
其	qí	八	
启动	qǐ dòng	口	
启发	qǐ fā	口	
启事	qǐ shì	口	
起到	qǐ dào	走	
起码	qǐ mǎ	走	
气体	qì tǐ	气	
气象	qì xiàng	气	
签	qiān	⺮	
签订	qiān dìng	⺮	
签名	qiān míng	⺮	
签约	qiān yuē	⺮	
签证	qiān zhèng	⺮	
签字	qiān zì	⺮	
前景	qián jǐng	刂	
前提	qián tí	刂	
欠	qiàn	欠	
枪	Qiāng	木	
强度	qiáng dù	弓	
强迫	qiǎng pò	弓	
墙壁	qiáng bì	土	
抢	qiāng	扌	
抢救	qiǎng jiù	扌	
悄悄	qiāo qiāo	忄	
敲	qiāo	攴	
敲门	qiāo mén	攴	
瞧	qiáo	目	
琴	qín	王	
勤奋	qín fèn	力	
青	Qīng	青	
清晨	qīng chén	氵	
清理	qīng lǐ	氵	
情节	qíng jié	忄	
情形	qíng xing	忄	
晴朗	qíng lǎng	日	
区域	qū yù	匸	
全都	quán dōu	入	
全世界	quán shì jiè	入	
泉	quán	水	
劝	quàn	力	
缺乏	quē fá	缶	
确立	què lì	石	
群体	qún tǐ	羊	
群众	qún zhòng	羊	
染	rǎn	木	
绕	rào	纟	
热量	rè liàng	灬	
热门	rè mén	灬	
人间	rén jiān	人	
人力	rén lì	人	
人士	rén shì	人	
人物	rén wù	人	
忍	rěn	心	
忍不住	rěn bu zhù	心	
忍受	rěn shòu	心	
认	rèn	讠	
认定	rèn dìng	讠	
扔	rēng	扌	
仍旧	réng jiù	亻	
如此	rú cǐ	女	
如同	rú tóng	女	
如下	rú xià	女	
入门	rù mén	入	
软	ruǎn	车	
软件	ruǎn jiàn	车	
洒	sǎ	氵	
散文	sǎn wén	攵	
杀	shā	木	
杀毒	shā dú	木	
沙漠	shā mò	氵	
傻	shǎ	亻	
山区	shān qū	山	
扇	shān	户	
扇子	shàn zi	户	
商标	shāng biāo	口	
上级	shàng jí	一	
上下	shàng xià	一	
上涨	shàng zhǎng	一	
稍	shāo	禾	
稍微	shāo wēi	禾	
蛇	shé	虫	
舍不得	shě bu de	舌	
舍得	shě de	舌	
设想	shè xiǎng	讠	
社	shè	礻	
社区	shè qū	礻	
射	shè	寸	
射击	shè jī	寸	
摄像	shè xiàng	扌	
摄像机	shè xiàng jī	扌	
摄影	shè yǐng	扌	
摄影师	shè yǐng shī	扌	
伸	shēn	亻	
深处	shēn chù	氵	
深度	shēn dù	氵	
神	Shén	礻	
神经	shén jīng	礻	
神奇	shén qí	礻	
神情	shén qíng	礻	
升高	shēng gāo	十	
生成	shēng chéng	生	
声	shēng	士	
胜负	shèng fù	⺼	
剩	shèng	刂	
剩下	shèng xià	刂	
失误	shī wù	大	
师傅	shī fu	巾	
诗歌	shī gē	讠	
十足	shí zú	十	
时常	shí cháng	日	
时光	shí guāng	日	
时机	shí jī	日	
时事	shí shì	日	
实惠	shí huì	宀	
使得	shǐ de	亻	
示范	shì fàn	示	
式	shì	弋	
势力	shì li	力	
视频	shì pín	见	
视为	shì wéi	见	
试图	shì tú	讠	
拾	shè	扌	
收购	shōu gòu	攵	
收集	shōu jí	攵	
收拾	shōu shi	攵	
手段	shǒu duàn	手	
手法	shǒu fǎ	手	
寿司	shòu sī	寸	
受灾	shòu zāi	又	
瘦	shòu	疒	
书法	shū fǎ	丨	
书柜	shū guì	丨	
书桌	shū zhuō	丨	
输出	shū chū	车	
蔬菜	shū cài	艹	
熟悉	shú xī	灬	
鼠	shǔ	鼠	
鼠标	shǔ biāo	鼠	
数目	shù mù	攵	
摔	shuāi	扌	
摔倒	shuāi dǎo	扌	
双手	shuāng shǒu	又	
水产品	shuǐ chǎn pǐn	水	
水分	shuǐ fèn	水	
水库	shuǐ kù	水	
水灾	shuǐ zāi	水	
睡眠	shuì mián	目	
说法	shuō fǎ	讠	
硕士	shuò shì	石	
私人	sī rén	禾	
思维	sī wéi	心	
四周	sì zhōu	囗	
搜	sōu	扌	
搜索	sōu suǒ	扌	
宿舍	sù shè	宀	
酸甜苦辣	suān tián kǔ là	酉	
随后	suí hòu	阝	
随意	suí yì	阝	
随着	suí zhe	阝	
岁月	suì yuè	山	
碎	suì	石	
损害	sǔn hài	扌	
损失	sǔn shī	扌	
所在	suǒ zài	户	
锁	suǒ	钅	
台风	tái fēng	口	
抬	tái	扌	
抬头	tái tóu	扌	
太空	tài kōng	大	
逃	táo	辶	
逃跑	táo pǎo	辶	
逃走	táo zǒu	辶	
桃	táo	木	
桃花	táo huā	木	
桃树	táo shù	木	
讨厌	tǎo yàn	讠	
特定	tè dìng	牛	
特性	tè xìng	牛	
特有	tè yǒu	牛	
提倡	tí chàng	扌	
提起	tí qǐ	扌	
提示	tí shì	扌	
题材	tí cái	页	
体积	tǐ jī	亻	
体力	tǐ lì	亻	
天才	tiān cái	大	
天然气	tiān rán qì	大	
天文	tiān wén	大	
厅	tīng	厂	
停留	tíng liú	亻	
通用	tōng yòng	辶	
偷	tōu	亻	
偷偷	tōu tōu	亻	
突破	tū pò	穴	
土豆	tǔ dòu	土	
吐	tǔ	口	
兔	tù	儿	
团长	tuán zhǎng	囗	
推行	tuī xíng	扌	
脱离	tuō lí	⺼	
外界	wài jiè	夕	
完了	wán le	宀	
微博	wēi bó	彳	
围绕	wéi rào	囗	
违法	wéi fǎ	辶	
违反	wéi fǎn	辶	
违规	wéi guī	辶	
唯一	wéi yī	口	
委托	wěi tuō	女	
卫星	wèi xīng	乛	
为难	wéi nán	丶	
为期	wéi qī	丶	
为止	wéi zhǐ	丶	
为主	wéi zhǔ	丶	
胃	wèi	⺼	
慰问	wèi wèn	心	
温和	wēn hé	氵	
文艺	wén yì	文	
卧室	wò shì	臣	
握	wò	扌	
污染	wū rǎn	氵	
污水	wū shuǐ	氵	
屋	wū	尸	
无奈	wú nài	无	
无疑	wú yí	无	
舞	wǔ	舛	
物价	wù jià	牛	
物业	wù yè	牛	
物质	wù zhì	牛	
误解	wù jiě	讠	
喜剧	xǐ jù	口	
戏	xì	戈	
戏剧	xì jù	戈	
西红柿	xī hóng shì	西	
西装	xī zhuāng	西	
吓	hè	口	
先后	xiān hòu	儿	
先前	xiān qián	儿	
鲜艳	xiān yàn	鱼	
闲	xián	门	
显	xiǎn	日	
现有	xiàn yǒu	王	
现状	xiàn zhuàng	王	
线索	xiàn suǒ	纟	
献	xiàn	犬	
乡	xiāng	幺	
乡村	xiāng cūn	幺	
相等	xiāng děng	目	
相声	xiàng sheng	目	
相应	xiāng yìng	目	
香肠	xiāng cháng	香	
详细	xiáng xì	讠	
享受	xiǎng shòu	亠	
向导	xiàng dǎo	口	
向前	xiàng qián	口	
向上	xiàng shàng	口	
象征	xiàng zhēng	豕	
消除	xiāo chú	氵	
消毒	xiāo dú	氵	
消防	xiāo fáng	氵	
消费者	xiāo fèi zhě	氵	
消极	xiāo jí	氵	
小偷儿	xiǎotōur5	小	
歇	xiē	欠	
协议	xié yì	十	
协议书	xié yì shū	十	
斜	xié	斗	
心态	xīn tài	心	
心疼	xīn téng	心	
辛苦	xīn kǔ	辛	
欣赏	xīn shǎng	欠	
信念	xìn niàn	亻	
信箱	xìn xiāng	亻	
行驶	xíng shǐ	行	
形态	xíng tài	彡	
性能	xìng néng	忄	
雄伟	xióng wěi	隹	
熊	Xióng	灬	
休闲	xiū xián	亻	
修复	xiū fù	亻	
修建	xiū jiàn	亻	
修养	xiū yǎng	亻	
虚心	xū xīn	虍	
许可	xǔ kě	讠	
选修	xuǎn xiū	辶	
学科	xué kē	子	
学位	xué wèi	子	
学者	xué zhě	子	
寻求	xún qiú	彐	
询问	xún wèn	讠	
押金	yā jīn	扌	
鸭子	yā zi	鸟	
亚军	yà jūn	一	
延伸	yán shēn	廴	
严厉	yán lì	一	
严肃	yán sù	一	
言语	yán yǔ	言	
研究所	yán jiū suǒ	石	
眼光	yǎn guāng	目	
邀请	yāo qǐng	辶	
摇头	yáo tóu	扌	
咬	yǎo	口	
也好	yě hǎo	乚	
业务	yè wù	一	
夜间	yè jiān	夕	
一辈子	yī bèi zi	一	
一带	yī dài	一	
一旦	yī dàn	一	
一句话	yī jù huà	一	
一口气	yī kǒu qì	一	
一流	yī liú	一	
一路	yī lù	一	
一身	yī shēn	一	
一下子	yī xià zi	一	
一向	yī xiàng	一	
依法	yī fǎ	亻	
依旧	yī jiù	亻	
依据	yī jù	亻	
依照	yī zhào	亻	
乙	yǐ	乙	
以便	yǐ biàn	人	
以往	yǐ wǎng	人	
意识	yì shí	心	
意味着	yì wèi zhe	心	
意志	yì zhì	心	
因而	yīn ér	囗	
饮料	yǐn liào	饣	
饮食	yǐn shí	饣	
印刷	yìn shuā	卩	
硬	yìng	石	
硬件	yìng jiàn	石	
拥抱	yōng bào	扌	
拥有	yōng yǒu	扌	
用不着	yòng bu zháo	用	
用户	yòng hù	用	
用来	yòng lái	用	
用于	yòng yú	用	
优惠	yōu huì	亻	
优先	yōu xiān	亻	
幽默	yōu mò	幺	
尤其	yóu qí	尢	
由此	yóu cǐ	田	
犹豫	yóu yù	犭	
游泳池	yóu yǒng chí	氵	
有毒	yǒu dú	月	
有害	yǒu hài	月	
有力	yǒu lì	月	
有利于	yǒu lì yú	月	
有着	yǒu zhe	月	
友谊	yǒu yì	又	
羽毛球	yǔ máo qiú	羽	
羽绒服	yǔ róng fú	羽	
雨水	Yǔ shuǐ	雨	
预备	yù bèi	页	
预期	yù qī	页	
元旦	Yuán dàn	儿	
园林	yuán lín	囗	
原理	yuán lǐ	厂	
原始	yuán shǐ	厂	
原先	yuán xiān	厂	
原有	yuán yǒu	厂	
远处	yuǎn chù	辶	
怨	yuàn	心	
愿	yuàn	心	
约束	yuē shù	纟	
月饼	yuè bǐng	月	
月球	yuè qiú	月	
阅览室	yuè lǎn shì	门	
运	yùn	辶	
运行	yùn xíng	辶	
灾	zāi	火	
灾害	zāi hài	火	
灾难	zāi nàn	火	
灾区	zāi qū	火	
再次	zài cì	冂	
再也	zài yě	冂	
在场	zài chǎng	土	
在内	zài nèi	土	
暂时	zàn shí	日	
暂停	zàn tíng	日	
糟	zāo	米	
糟糕	zāo gāo	米	
早期	zǎo qī	日	
增	zēng	土	
增产	zēng chǎn	土	
增大	zēng dà	土	
增多	zēng duō	土	
增强	zēng qiáng	土	
赠	zèng	贝	
赠送	zèng sòng	贝	
摘	zhāi	扌	
展览	zhǎn lǎn	尸	
展示	zhǎn shì	尸	
展现	zhǎn xiàn	尸	
占领	zhàn lǐng	⺊	
占有	zhàn yǒu	⺊	
长度	cháng dù	长	
长寿	Cháng shòu	长	
涨	zhǎng	氵	
涨价	zhǎng jià	氵	
掌握	zhǎng wò	手	
招生	zhāo shēng	扌	
招手	zhāo shǒu	扌	
珍贵	zhēn guì	王	
珍惜	zhēn xī	王	
珍珠	zhēn zhū	王	
真诚	zhēn chéng	目	
真理	zhēn lǐ	目	
真相	zhēn xiàng	目	
诊断	zhěn duàn	讠	
振动	zhèn dòng	扌	
震惊	zhèn jīng	雨	
争议	zhēng yì	亅	
挣	zhēng	扌	
挣钱	zhèng qián	扌	
正版	zhèng bǎn	止	
正规	zhèng guī	止	
正如	zhèng rú	止	
正义	zhèng yì	止	
证实	zhèng shí	讠	
证书	zhèng shū	讠	
之内	zhī nèi	丿	
之外	zhī wài	丿	
之下	zhī xià	丿	
之中	zhī zhōng	丿	
支出	zhī chū	支	
支配	zhī pèi	支	
执行	zhí xíng	扌	
直线	zhí xiàn	目	
值班	zhí bān	亻	
职能	zhí néng	耳	
职位	zhí wèi	耳	
职务	zhí wù	耳	
只不过	zhǐ bu guò	口	
只见	zhǐ jiàn	口	
指标	zhǐ biāo	扌	
指甲	zhǐ jia	扌	
指示	zhǐ shì	扌	
指责	zhǐ zé	扌	
至	zhì	至	
制成	zhì chéng	刂	
制约	zhì yuē	刂	
治安	zhì ān	氵	
治理	zhì lǐ	氵	
中毒	zhòng dú	丨	
中断	zhōng duàn	丨	
中秋节	Zhōng qiū jié	丨	
中央	zhōng yāng	丨	
中药	zhōng yào	丨	
终点	zhōng diǎn	纟	
终身	zhōng shēn	纟	
终止	zhōng zhǐ	纟	
众多	zhòng duō	人	
周期	zhōu qī	口	
竹子	zhú zi	竹	
主办	zhǔ bàn	丶	
主导	zhǔ dǎo	丶	
主观	zhǔ guān	丶	
主管	zhǔ guǎn	丶	
主体	zhǔ tǐ	丶	
助理	zhù lǐ	力	
助手	zhù shǒu	力	
注册	zhù cè	氵	
注射	zhù shè	氵	
注视	zhù shì	氵	
注重	zhù zhòng	氵	
祝贺	zhù hè	礻	
专辑	zhuān jí	一	
专利	zhuān lì	一	
转化	zhuǎn huà	车	
转换	zhuǎn huàn	车	
转让	zhuǎn ràng	车	
转向	zhuǎn xiàng	车	
装饰	zhuāng shì	衣	
撞	zhuàng	扌	
资本	zī běn	贝	
资产	zī chǎn	贝	
资助	zī zhù	贝	
仔细	zǐ xì	亻	
紫	zǐ	糸	
自豪	zì háo	自	
自杀	zì shā	自	
自愿	zì yuàn	自	
子弹	zǐ dàn	子	
总裁	zǒng cái	心	
总数	zǒng shù	心	
总算	zǒng suàn	心	
总体	zǒng tǐ	心	
阻碍	zǔ ài	阝	
组织	zǔ zhī	纟	
醉	zuì	酉	
尊敬	zūn jìng	寸	
尊重	zūn zhòng	寸	
遵守	zūn shǒu	辶	
''';

const hsk6Str = '''
挨	āi	扌	
挨打	ái dǎ	扌	
挨着	āi zhe	扌	
安检	ān jiǎn	宀	
罢工	bà gōng	罒	
罢了	bà le	罒	
白领	bái lǐng	白	
百分点	bǎi fēn diǎn	白	
办公	bàn gōng	力	
办事处	bàn shì chù	力	
办学	bàn xué	力	
半决赛	bàn jué sài	十	
傍晚	bàng wǎn	亻	
保健	bǎo jiàn	亻	
报刊	bào kān	扌	
报考	bào kǎo	扌	
抱歉	bào qiàn	扌	
暴风雨	bào fēng yǔ	日	
暴力	bào lì	日	
暴露	bào lù	日	
暴雨	bào yǔ	日	
爆	bào	火	
爆发	bào fā	火	
爆炸	bào zhà	火	
悲惨	bēi cǎn	心	
背心	bèi xīn	⺼	
背着	bēi zhe	⺼	
被告	bèi gào	衤	
奔跑	bēn pǎo	大	
本地	běn dì	木	
本期	běn qī	木	
本身	běn shēn	木	
本土	běn tǔ	木	
本质	běn zhì	木	
逼	bī	辶	
笔试	bǐ shì	⺮	
必将	bì jiāng	心	
必修	bì xiū	心	
闭	bì	门	
边缘	biān yuán	辶	
编制	biān zhì	纟	
扁	Piān	户	
变更	biàn gēng	又	
变换	biàn huàn	又	
变形	biàn xíng	又	
便	biàn	亻	
便是	biàn shì	亻	
遍地	biàn dì	辶	
表面上	biǎo miàn shang	衣	
病房	bìng fáng	疒	
病情	bìng qíng	疒	
拨打	bō dǎ	扌	
波动	bō dòng	氵	
波浪	bō làng	氵	
播	bō	扌	
补考	bǔ kǎo	衤	
补课	bǔ kè	衤	
补习	bǔ xí	衤	
补助	bǔ zhù	衤	
捕	bǔ	扌	
不便	bù biàn	一	
不成	bù chéng	一	
不见	bù jiàn	一	
不仅仅	bù jǐn jǐn	一	
不禁	bù jīn	一	
不料	bù liào	一	
不通	bù tōng	一	
不再	bù zài	一	
不怎么	bù zěn me	一	
不怎么样	bù zěn me yàng	一	
不值	bù zhí	一	
不至于	bù zhì yú	一	
布满	bù mǎn	巾	
部队	bù duì	阝	
采纳	cǎi nà	釆	
踩	cǎi	足	
参赛	cān sài	厶	
参展	cān zhǎn	厶	
餐	cān	食	
残疾	cán jí	歹	
残疾人	cán jí rén	歹	
残酷	cán kù	歹	
惨	cǎn	忄	
仓库	cāng kù	人	
藏	Zàng	艹	
操纵	cāo zòng	扌	
侧	cè	亻	
厕所	cè suǒ	厂	
测定	cè dìng	氵	
策略	cè lu:è	⺮	
策划	cè huà	⺮	
层面	céng miàn	尸	
查出	chá chū	木	
查看	chá kàn	木	
差异	chā yì	工	
拆迁	chāi qiān	扌	
产量	chǎn liàng	亠	
昌盛	chāng shèng	日	
常规	cháng guī	巾	
常年	cháng nián	巾	
厂商	chǎng shāng	厂	
场地	chǎng dì	土	
场馆	chǎng guǎn	土	
场景	chǎng jǐng	土	
畅通	chàng tōng	日	
超	chāo	走	
超出	chāo chū	走	
炒	chǎo	火	
炒股	chǎo gǔ	火	
炒作	chǎo zuò	火	
车号	chē hào	车	
车牌	chē pái	车	
车展	chē zhǎn	车	
撤离	chè lí	扌	
撤销	chè xiāo	扌	
撑	chēng	扌	
成分	chéng fèn	戈	
成品	chéng pǐn	戈	
承诺	chéng nuò	手	
城区	chéng qū	土	
城乡	chéng xiāng	土	
城镇	chéng zhèn	土	
持有	chí yǒu	扌	
冲击	chōng jī	冫	
崇拜	chóng bài	山	
宠物	chǒng wù	宀	
出场	chū chǎng	凵	
出动	chū dòng	凵	
出访	chū fǎng	凵	
出路	chū lù	凵	
出面	chū miàn	凵	
出名	chū míng	凵	
出入	chū rù	凵	
出事	chū shì	凵	
出台	chū tái	凵	
出行	chū xíng	凵	
初等	chū děng	刀	
除	chú	阝	
厨师	chú shī	厂	
储存	chǔ cún	亻	
处处	chù chù	夂	
处长	chù zhǎng	夂	
传出	chuán chū	亻	
传媒	chuán méi	亻	
传输	chuán shū	亻	
传言	chuán yán	亻	
船员	chuán yuán	舟	
船长	chuán zhǎng	舟	
船只	chuán zhī	舟	
串	chuàn	丨	
窗口	chuāng kǒu	穴	
创办	chuàng bàn	刂	
创建	chuàng jiàn	刂	
创意	chuàng yì	刂	
此处	cǐ chù	止	
此次	cǐ cì	止	
此前	cǐ qián	止	
此事	cǐ shì	止	
此致	cǐ zhì	止	
次数	cì shù	欠	
从不	cóng bù	人	
从没	cóng méi	人	
醋	cù	酉	
村庄	cūn zhuāng	木	
错过	cuò guò	钅	
搭	dā	扌	
搭档	dā dàng	扌	
搭配	dā pèi	扌	
打动	dǎ dòng	扌	
打断	dǎ duàn	扌	
打发	dǎ fa	扌	
打官司	dǎ guān si	扌	
打牌	dǎ pái	扌	
打印机	dǎ yìn jī	扌	
打造	dǎ zào	扌	
大道	dà dào	大	
大街	dà jiē	大	
大力	dà lì	大	
大米	dà mǐ	大	
大批	dà pī	大	
大赛	dà sài	大	
大师	dà shī	大	
大使	dà shǐ	大	
待会儿	dāi huì r	彳	
单打	dān dǎ	丷	
担忧	dān yōu	扌	
诞生	dàn shēng	讠	
当成	dàng chéng	⺌	
当天	dāng tiān	⺌	
当作	dàng zuò	⺌	
党	Dǎng	儿	
档	dǎng	木	
档案	dàng àn	木	
岛	dǎo	山	
到期	dào qī	刂	
盗版	dào bǎn	皿	
道教	Dào jiào	辶	
道歉	dào qiàn	辶	
地板	dì bǎn	土	
地名	dì míng	土	
地下室	dì xià shì	土	
低头	dī tóu	亻	
低温	dī wēn	亻	
滴	dī	氵	
抵达	dǐ dá	扌	
抵抗	dǐ kàng	扌	
电车	diàn chē	曰	
电动	diàn dòng	曰	
电力	diàn lì	曰	
电器	diàn qì	曰	
吊	diào	口	
调研	diào yán	讠	
跌	diē	足	
定价	dìng jià	宀	
定时	dìng shí	宀	
定位	dìng wèi	宀	
动画	dòng huà	力	
都市	dū shì	阝	
斗争	dòu zhēng	斗	
毒品	dú pǐn	母	
赌	dǔ	贝	
赌博	dǔ bó	贝	
渡	dù	氵	
端	duān	立	
端午节	Duān wǔ jié	立	
短片	duǎn piàn	矢	
队伍	duì wǔ	阝	
对抗	duì kàng	寸	
对外	duì wài	寸	
蹲	dūn	足	
多半	duō bàn	夕	
多方面	duō fāng miàn	夕	
多媒体	duō méi tǐ	夕	
夺	duó	大	
夺取	duó qǔ	大	
恩人	ēn rén	心	
儿科	ér kē	儿	
发病	fā bìng	又	
发电	fā diàn	又	
发放	fā fàng	又	
发怒	fā nù	又	
发起	fā qǐ	又	
发言人	fā yán rén	又	
发炎	fā yán	又	
法庭	fǎ tíng	氵	
法语	Fǎ yǔ	氵	
番	Pān	田	
番茄	fān qié	田	
凡是	fán shì	几	
繁殖	fán zhí	糸	
反抗	fǎn kàng	又	
反问	fǎn wèn	又	
反响	fǎn xiǎng	又	
犯	fàn	犭	
犯规	fàn guī	犭	
犯罪	fàn zuì	犭	
防范	fáng fàn	阝	
防守	fáng shǒu	阝	
房价	fáng jià	户	
仿佛	fǎng fú	亻	
飞船	fēi chuán	飞	
飞行员	fēi xíng yuán	飞	
肺	fèi	⺼	
分工	fēn gōng	刀	
分裂	fēn liè	刀	
愤怒	fèn nù	忄	
风暴	fēng bào	风	
峰会	fēng huì	山	
奉献	fèng xiàn	大	
佛	Fó	亻	
佛教	Fó jiào	亻	
服	fú	月	
浮	fú	氵	
父女	fù nǚ	父	
父子	fù zǐ	父	
妇女	fù nǚ	女	
负	fù	贝	
复苏	fù sū	夊	
副	fù	刂	
富人	fù rén	宀	
富有	fù yǒu	宀	
改装	gǎi zhuāng	攵	
杆	gān	木	
肝	gān	⺼	
赶不上	gǎn bù shàng	走	
赶忙	gǎn máng	走	
赶上	gǎn shàng	走	
敢于	gǎn yú	攵	
感人	gǎn rén	心	
干涉	gān shè	十	
刚好	gāng hǎo	刂	
岗位	gǎng wèi	山	
港口	gǎng kǒu	氵	
高层	gāo céng	高	
高档	gāo dàng	高	
高等	gāo děng	高	
高峰	gāo fēng	高	
高考	gāo kǎo	高	
高科技	gāo kē jì	高	
高手	gāo shǒu	高	
稿子	gǎo zi	禾	
歌唱	gē chàng	欠	
歌词	gē cí	欠	
歌星	gē xīng	欠	
革新	gé xīn	革	
给予	jǐ yǔ	纟	
更是	gèng shì	曰	
工商	gōng shāng	工	
公	gōng	八	
公安	gōng ān	八	
公鸡	gōng jī	八	
公众	gōng zhòng	八	
公主	gōng zhǔ	八	
攻击	gōng jī	攵	
供给	gōng jǐ	亻	
宫	Gōng	宀	
巩固	gǒng gù	工	
贡献	gòng xiàn	贝	
构建	gòu jiàn	木	
姑姑	gū gu	女	
孤独	gū dú	子	
孤儿	gū ér	子	
古典	gǔ diǎn	口	
股	gǔ	⺼	
股东	gǔ dōng	⺼	
股票	gǔ piào	⺼	
故障	gù zhàng	攵	
顾	Gù	页	
刮	guā	刂	
拐	guǎi	扌	
关爱	guān ài	丷	
关联	guān lián	丷	
观光	guān guāng	见	
官司	guān si	宀	
管道	guǎn dào	⺮	
光辉	guāng huī	儿	
广阔	guǎng kuò	广	
轨道	guǐ dào	车	
跪	guì	足	
国产	guó chǎn	囗	
国歌	guó gē	囗	
国会	Guó huì	囗	
国旗	guó qí	囗	
国王	guó wáng	囗	
果酱	guǒ jiàng	木	
果树	guǒ shù	木	
过渡	guò dù	辶	
过后	guò hòu	辶	
过时	guò shí	辶	
海报	hǎi bào	氵	
海底	hǎi dǐ	氵	
海军	hǎi jūn	氵	
海浪	hǎi làng	氵	
海外	hǎi wài	氵	
海湾	Hǎi wān	氵	
海洋	hǎi yáng	氵	
好不容易	hǎo bù róng yì	女	
好容易	hǎo róng yì	女	
好似	hǎo sì	女	
好学	hǎo xué	女	
好转	hǎo zhuǎn	女	
合约	hé yuē	口	
和谐	hé xié	口	
核心	hé xīn	木	
黑夜	hēi yè	黑	
很难说	hěn nánshuō	彳	
狠	hěn	犭	
横	héng	木	
衡量	héng liáng	行	
宏大	hóng dà	宀	
洪水	hóng shuǐ	氵	
忽略	hū lu:è	心	
壶	hú	士	
互动	hù dòng	二	
户外	hù wài	户	
护	hù	扌	
花费	huā fèi	艹	
花瓶	huā píng	艹	
花生	huā shēng	艹	
化解	huà jiě	匕	
幻想	huàn xiǎng	幺	
患者	huàn zhě	心	
皇帝	huáng dì	白	
回应	huí yìng	囗	
毁	huǐ	殳	
会见	huì jiàn	人	
会长	huì zhǎng	人	
绘画	huì huà	纟	
昏	hūn	日	
混	hún	氵	
混合	hùn hé	氵	
混乱	hùn luàn	氵	
活跃	huó yuè	氵	
火箭	huǒ jiàn	火	
机动车	jī dòng chē	木	
机关	jī guān	木	
机械	jī xiè	木	
基督教	Jī dū jiào	土	
激情	jī qíng	氵	
吉利	Jí lì	口	
吉祥	jí xiáng	口	
极端	jí duān	木	
急救	jí jiù	心	
疾病	jí bìng	疒	
集	jí	隹	
加盟	jiā méng	力	
茄子	qié zi	艹	
家电	jiā diàn	宀	
家园	jiā yuán	宀	
嘉宾	jiā bīn	口	
假日	jià rì	亻	
尖	jiān	小	
监测	jiān cè	皿	
监督	jiān dū	皿	
捡	jiǎn	扌	
简介	jiǎn jiè	⺮	
剑	jiàn	刂	
鉴定	jiàn dìng	金	
箭	jiàn	⺮	
将军	Jiāng jūn	丬	
讲课	jiǎng kè	讠	
酱	jiàng	酉	
酱油	jiàng yóu	酉	
骄傲	jiāo ào	马	
焦点	jiāo diǎn	灬	
脚印	jiǎo yìn	⺼	
教堂	jiào táng	攵	
教育部	Jiào yù bù	攵	
接收	jiē shōu	扌	
揭	Jiē	扌	
街头	jiē tóu	行	
节假日	jié jià rì	艹	
节能	jié néng	艹	
节奏	jié zòu	艹	
杰出	jié chū	木	
截止	jié zhǐ	戈	
截至	jié zhì	戈	
解	Xiè	角	
解说	jiě shuō	角	
界	jiè	田	
借鉴	jiè jiàn	亻	
金额	jīn é	金	
金钱	jīn qián	金	
金融	jīn róng	金	
尽	jǐn	尸	
近日	jìn rì	辶	
近视	jìn shì	辶	
进攻	jìn gōng	辶	
惊人	jīng rén	忄	
惊喜	jīng xǐ	忄	
精	jīng	米	
精美	jīng měi	米	
精品	jīng pǐn	米	
井	Jǐng	二	
景	Jǐng	日	
景点	jǐng diǎn	日	
净	jìng	冫	
纠纷	jiū fēn	纟	
纠正	jiū zhèng	纟	
酒水	jiǔ shuǐ	酉	
救命	jiù mìng	攵	
救援	jiù yuán	攵	
救助	jiù zhù	攵	
就是说	jiù shì shuō	尢	
就算	jiù suàn	尢	
剧	jù	刂	
据	jū	扌	
捐	juān	扌	
捐款	juān kuǎn	扌	
捐赠	juān zèng	扌	
捐助	juān zhù	扌	
决策	jué cè	冫	
绝	jué	纟	
绝大多数	jué dà duō shù	纟	
觉	jiào	见	
觉悟	jué wù	见	
军队	jūn duì	车	
军舰	jūn jiàn	车	
军事	jūn shì	车	
开创	kāi chuàng	廾	
开关	kāi guān	廾	
开设	kāi shè	廾	
开通	kāi tōng	廾	
开头	kāi tóu	廾	
开夜车	kāi yè chē	廾	
看得见	kàn dé jiàn	目	
看得起	kàn de qǐ	目	
看管	kān guǎn	目	
看好	kān hǎo	目	
看作	kàn zuò	目	
康复	kāng fù	广	
抗议	kàng yì	扌	
考场	kǎo chǎng	耂	
考题	kǎo tí	耂	
科研	kē yán	禾	
客车	kè chē	宀	
肯	kěn	⺼	
空军	kōng jūn	穴	
口试	kǒu shì	口	
扣	kòu	扌	
酷	kù	酉	
跨	kuà	足	
快车	kuài chē	忄	
宽阔	kuān kuò	宀	
矿	kuàng	石	
阔	kuò	门	
啦	lā	口	
来往	lái wǎng	木	
赖	Lài	贝	
栏目	lán mù	木	
蓝领	lán lǐng	艹	
蓝天	lán tiān	艹	
懒	lǎn	忄	
牢	láo	牛	
老乡	lǎo xiāng	老	
乐曲	yuè qǔ	丿	
冷气	lěng qì	冫	
冷水	lěng shuǐ	冫	
礼堂	lǐ táng	礻	
理	lǐ	王	
理财	lǐ cái	王	
理智	lǐ zhì	王	
利	Lì	刂	
联盟	lián méng	耳	
联赛	lián sài	耳	
联手	lián shǒu	耳	
凉鞋	liáng xié	冫	
两侧	liǎng cè	一	
两手	liǎng shǒu	一	
聊	liáo	耳	
聊天儿	liáo tiān r	耳	
料	liào	斗	
裂	liè	衣	
灵活	líng huó	彐	
领取	lǐng qǔ	页	
领袖	lǐng xiù	页	
另	lìng	口	
流感	liú gǎn	氵	
留言	liú yán	田	
楼道	lóu dào	木	
楼房	lóu fáng	木	
陆军	lù jūn	阝	
录像	lù xiàng	彐	
录音机	lù yīn jī	彐	
路过	lù guò	足	
露	Lù	雨	
旅店	lǚ diàn	方	
绿化	lǜ huà	纟	
马车	mǎ chē	马	
嘛	má	口	
埋	mái	土	
馒头	mán tou	饣	
慢车	màn chē	忄	
盲人	máng rén	目	
没收	mò shōu	氵	
梅花	méi huā	木	
美容	měi róng	羊	
蒙	Méng	艹	
猛	měng	犭	
秘书长	mì shū zhǎng	禾	
棉	mián	木	
免得	miǎn de	儿	
面对面	miàn duì miàn	面	
面向	miàn xiàng	面	
妙	miào	女	
灭	miè	火	
民歌	mín gē	民	
民工	mín gōng	民	
民警	mín jǐng	民	
民意	mín yì	民	
民主	mín zhǔ	民	
名额	míng é	口	
名胜	míng shèng	口	
名义	míng yì	口	
名誉	míng yù	口	
明日	míng rì	日	
命	mìng	口	
膜	mó	⺼	
磨	mó	石	
墨水	mò shuǐ	土	
母	mǔ	母	
母鸡	mǔ jī	母	
母女	mǔ nǚ	母	
母子	mǔ zǐ	母	
墓	mù	土	
拿走	ná zǒu	手	
奶粉	nǎi fěn	女	
奶牛	nǎi niú	女	
难忘	nán wàng	又	
内地	Nèi dì	入	
内外	nèi wài	入	
内衣	nèi yī	入	
能否	néng fǒu	⺼	
泥	ní	氵	
扭	niǔ	扌	
排行榜	pái háng bǎng	扌	
派出	pài chū	氵	
判	pàn	刂	
盼望	pàn wàng	目	
泡	pāo	氵	
炮	bāo	火	
陪同	péi tóng	阝	
配置	pèi zhì	酉	
皮球	pí qiú	皮	
偏	piān	亻	
贫困	pín kùn	贝	
品牌	pǐn pái	口	
聘请	pìn qǐng	耳	
平凡	píng fán	广	
平方米	píng fāng mǐ	广	
平衡	píng héng	广	
平台	píng tái	广	
评	píng	讠	
评选	píng xuǎn	讠	
屏幕	píng mù	户	
坡	pō	土	
扑	pū	扌	
铺	pù	钅	
欺负	qī fu	欠	
奇妙	qí miào	大	
企图	qǐ tú	人	
起点	qǐ diǎn	走	
起诉	qǐ sù	走	
气氛	qì fēn	气	
恰当	qià dàng	忄	
恰好	qià hǎo	忄	
恰恰	qià qià	忄	
牵	qiān	大	
铅笔	qiān bǐ	钅	
谦虚	qiān xū	讠	
前方	qián fāng	刂	
前来	qián lái	刂	
潜力	qián lì	氵	
强盗	qiáng dào	弓	
强化	qiáng huà	弓	
强势	qiáng shì	弓	
强壮	qiáng zhuàng	弓	
桥梁	qiáo liáng	木	
巧妙	qiǎo miào	工	
切实	qiè shí	刀	
亲属	qīn shǔ	立	
亲眼	qīn yǎn	立	
侵犯	qīn fàn	亻	
倾向	qīng xiàng	亻	
清	Qīng	氵	
清洁	qīng jié	氵	
清洁工	qīng jié gōng	氵	
清明节	Qīng míng jié	氵	
清洗	qīng xǐ	氵	
情绪	qíng xù	忄	
求职	qiú zhí	氺	
球拍	qiú pāi	王	
球星	qiú xīng	王	
球员	qiú yuán	王	
区分	qū fēn	匸	
渠道	qú dào	氵	
取款	qǔ kuǎn	又	
取款机	qǔ kuǎn jī	又	
去掉	qù diào	厶	
全力	quán lì	入	
全新	quán xīn	入	
权	Quán	木	
权力	quán lì	木	
券	quàn	刀	
缺陷	quē xiàn	缶	
却是	què shì	卩	
让座	ràng zuò	讠	
热点	rè diǎn	灬	
热水	rè shuǐ	灬	
热水器	rè shuǐ qì	灬	
热线	rè xiàn	灬	
人权	rén quán	人	
认同	rèn tóng	讠	
日夜	rì yè	日	
日语	Rì yǔ	日	
融合	róng hé	鬲	
融入	róng rù	鬲	
如	rú	女	
如一	rú yī	女	
乳制品	rǔ zhì pǐn	乚	
入	rù	入	
入学	rù xué	入	
若	ruò	艹	
塞	Sāi	土	
赛	sài	贝	
赛场	sài chǎng	贝	
三明治	sān míng zhì	一	
丧失	sàng shī	十	
山峰	shān fēng	山	
山谷	shān gǔ	山	
山坡	shān pō	山	
伤口	shāng kǒu	亻	
伤亡	shāng wáng	亻	
伤员	shāng yuán	亻	
商城	Shāng chéng	口	
上班族	shàng bān zú	一	
上当	shàng dàng	一	
上帝	Shàng dì	一	
上市	shàng shì	一	
上台	shàng tái	一	
上演	shàng yǎn	一	
勺	sháo	勹	
少儿	shào ér	小	
舌头	shé tou	舌	
设计师	shè jì shī	讠	
涉及	shè jí	氵	
深化	shēn huà	氵	
深深	shēn shēn	氵	
审查	shěn chá	宀	
升级	shēng jí	十	
升学	shēng xué	十	
升值	shēng zhí	十	
生活费	shēng huó fèi	生	
省钱	shěng qián	目	
圣诞节	Shèng dàn jié	土	
盛行	shèng xíng	皿	
师父	shī fu	巾	
师生	shī shēng	巾	
时而	shí ér	日	
时节	shí jié	日	
时期	shí qī	日	
时时	shí shí	日	
时装	shí zhuāng	日	
实践	shí jiàn	宀	
食欲	shí yù	食	
市民	shì mín	巾	
事后	shì hòu	亅	
试点	shì diǎn	讠	
适当	shì dàng	辶	
识	shí	讠	
识字	shí zì	讠	
收藏	shōu cáng	攵	
收取	shōu qǔ	攵	
收养	shōu yǎng	攵	
手续费	shǒu xù fèi	手	
首次	shǒu cì	首	
首脑	shǒu nǎo	首	
首席	shǒu xí	首	
首相	shǒu xiàng	首	
书房	shū fáng	丨	
薯片	shǔ piàn	艹	
薯条	shǔ tiáo	艹	
双打	shuāng dǎ	又	
爽	shuǎng	爻	
水泥	shuǐ ní	水	
税	shuì	禾	
顺	shùn	页	
说明书	shuō míng shū	讠	
说实话	shuō shí huà	讠	
司长	sī zhǎng	口	
死亡	sǐ wáng	歹	
四处	sì chù	囗	
寺	sì	寸	
送礼	sòng lǐ	辶	
送行	sòng xíng	辶	
素质	sù zhì	糸	
算了	suàn le	⺮	
算是	suàn shì	⺮	
虽	suī	虫	
岁数	suì shu	山	
塔	tǎ	土	
踏	tā	足	
踏实	tā shi	足	
台灯	tái dēng	口	
太阳能	tài yáng néng	大	
叹气	tàn qì	口	
探索	tàn suǒ	扌	
探讨	tàn tǎo	扌	
趟	tāng	走	
掏	tāo	扌	
特	tè	牛	
特大	tè dà	牛	
特地	tè dì	牛	
特快	tè kuài	牛	
特意	tè yì	牛	
疼痛	téng tòng	疒	
踢	tī	足	
提交	tí jiāo	扌	
提升	tí shēng	扌	
天然	tiān rán	大	
天堂	tiān táng	大	
天下	tiān xià	大	
添	tiān	氵	
田	Tián	田	
田径	tián jìng	田	
跳水	tiào shuǐ	足	
听取	tīng qǔ	口	
通报	tōng bào	辶	
通道	Tōng dào	辶	
通红	tōng hóng	辶	
通话	tōng huà	辶	
通行	tōng xíng	辶	
通讯	tōng xùn	辶	
同	tóng	口	
同胞	tóng bāo	口	
同期	tóng qī	口	
同行	tóng háng	口	
同一	tóng yī	口	
铜牌	tóng pái	钅	
头疼	tóu téng	大	
投票	tóu piào	扌	
透露	tòu lù	辶	
图书	tú shū	囗	
徒弟	tú dì	彳	
途径	tú jìng	辶	
团队	tuán duì	囗	
推出	tuī chū	扌	
退票	tuì piào	辶	
吞	tūn	口	
托	tuō	扌	
拖	tuō	扌	
拖鞋	tuō xié	扌	
挖	wā	扌	
娃娃	wá wa	女	
哇	wā	口	
外币	wài bì	夕	
外部	wài bù	夕	
外出	wài chū	夕	
外观	wài guān	夕	
外科	wài kē	夕	
外来	wài lái	夕	
外头	wài tou	夕	
外衣	wài yī	夕	
外资	wài zī	夕	
弯曲	wān qū	弓	
顽皮	wán pí	页	
顽强	wán qiáng	页	
王后	wáng hòu	王	
王子	wáng zǐ	王	
网吧	wǎng bā	网	
网页	wǎng yè	网	
往后	wǎng hòu	彳	
往来	wǎng lái	彳	
往年	wǎng nián	彳	
望见	wàng jiàn	月	
危机	wēi jī	㔾	
威胁	wēi xié	女	
微波炉	wēi bō lú	彳	
维生素	wéi shēng sù	纟	
为此	wèi cǐ	丶	
为何	wèi hé	丶	
文娱	wén yú	文	
卧铺	wò pù	臣	
乌云	wū yún	丿	
无边	wú biān	无	
无关	wú guān	无	
无效	wú xiào	无	
舞蹈	wǔ dǎo	舛	
物品	wù pǐn	牛	
误	wù	讠	
吸毒	xī dú	口	
牺牲	xī shēng	牛	
洗衣粉	xǐ yī fěn	氵	
戏曲	xì qǔ	戈	
细胞	xì bāo	纟	
细菌	xì jūn	纟	
西班牙语	Xī bān yá yǔ	西	
先锋	xiān fēng	儿	
嫌	xián	女	
显出	xiǎn chū	日	
险	xiǎn	阝	
线路	xiàn lù	纟	
陷入	xiàn rù	阝	
响声	xiǎng shēng	口	
想不到	xiǎng bu dào	心	
消耗	xiāo hào	氵	
消灭	xiāo miè	氵	
小费	xiǎo fèi	小	
小麦	xiǎo mài	小	
小于	xiǎo yú	小	
晓得	xiǎo de	日	
笑脸	xiào liǎn	⺮	
笑容	xiào róng	⺮	
笑声	xiào shēng	⺮	
协调	xié tiáo	十	
协会	xié huì	十	
协商	xié shāng	十	
协助	xié zhù	十	
写字楼	xiě zì lóu	冖	
写字台	xiě zì tái	冖	
心灵	xīn líng	心	
心愿	xīn yuàn	心	
心脏	xīn zàng	心	
心脏病	xīn zàng bìng	心	
新人	xīn rén	斤	
新兴	Xīn xīng	斤	
薪水	xīn shuǐ	艹	
信仰	xìn yǎng	亻	
信用	xìn yòng	亻	
行程	xíng chéng	行	
形	xíng	彡	
兴旺	xīng wàng	八	
凶	xiōng	凵	
凶手	xiōng shǒu	凵	
修车	xiū chē	亻	
袖珍	xiù zhēn	衤	
悬	xuán	心	
旋转	xuán zhuǎn	方	
选拔	xuǎn bá	辶	
选举	xuǎn jǔ	辶	
学会	xué huì	子	
学员	xué yuán	子	
血管	xuè guǎn	血	
血液	xuè yè	血	
循环	xún huán	彳	
压迫	yā pò	厂	
烟花	yān huā	火	
沿	yán	氵	
沿海	yán hǎi	氵	
沿着	yán zhe	氵	
研发	yán fā	石	
眼看	yǎn kàn	目	
演奏	yǎn zòu	氵	
宴会	yàn huì	宀	
洋	yáng	氵	
仰	Yǎng	亻	
养老	yǎng lǎo	丷	
氧气	yǎng qì	气	
样	yàng	木	
药品	yào pǐn	艹	
要不然	yào bù rán	覀	
要好	yào hǎo	覀	
要么	yào me	覀	
要素	yào sù	覀	
野	yě	里	
野生	yě shēng	里	
一次性	yī cì xìng	一	
一代	yī dài	一	
一道	yī dào	一	
一番	yì fān	一	
一贯	yī guàn	一	
一路上	yī lù shàng	一	
一模一样	yī mú yī yàng	一	
一齐	yī qí	一	
一时	yī shí	一	
一同	yī tóng	一	
一行	yī xíng	一	
医药	yī yào	匸	
依次	yī cì	亻	
依赖	yī lài	亻	
仪器	yí qì	亻	
仪式	yí shì	亻	
遗憾	yí hàn	辶	
艺人	yì rén	艹	
议题	yì tí	讠	
异常	yì cháng	廾	
意想不到	yì xiǎng bù dào	心	
意愿	yì yuàn	心	
因	yīn	囗	
因素	yīn sù	囗	
阴谋	yīn móu	阝	
阴影	yīn yǐng	阝	
音量	yīn liàng	音	
音像	yīn xiàng	音	
隐藏	yǐn cáng	阝	
隐私	yǐn sī	阝	
印	Yìn	卩	
应对	yìng duì	广	
应急	yìng jí	广	
英雄	yīng xióng	艹	
迎来	yíng lái	辶	
影迷	yǐng mí	彡	
影响力	yǐng xiǎng lì	彡	
影星	yǐng xīng	彡	
用处	yòng chu	用	
用得着	yòng de zháo	用	
用法	yòng fǎ	用	
用品	yòng pǐn	用	
用心	yòng xīn	用	
优质	yōu zhì	亻	
游人	yóu rén	氵	
游玩	yóu wán	氵	
游戏机	yóu xì jī	氵	
游行	yóu xíng	氵	
有关	yǒu guān	月	
有没有	yǒu méi yǒu	月	
有事	yǒu shì	月	
于	Yú	二	
娱乐	yú lè	女	
愉快	yú kuài	忄	
与	yú	一	
宇航员	yǔ háng yuán	宀	
雨衣	yǔ yī	雨	
预约	yù yuē	页	
元素	yuán sù	儿	
园	Yuán	囗	
园地	yuán dì	囗	
原	Yuán	厂	
原告	yuán gào	厂	
原谅	yuán liàng	厂	
圆珠笔	yuán zhū bǐ	囗	
援助	yuán zhù	扌	
缘故	yuán gù	纟	
远方	yuǎn fāng	辶	
远离	yuǎn lí	辶	
远远	yuǎn yuǎn	辶	
约定	yuē dìng	纟	
晕	yūn	日	
晕车	yùn chē	日	
允许	yǔn xǔ	儿	
运作	yùn zuò	辶	
杂	zá	木	
再生	zài shēng	冂	
再说	zài shuō	冂	
遭到	zāo dào	辶	
遭受	zāo shòu	辶	
遭遇	zāo yù	辶	
早晚	zǎo wǎn	日	
增进	zēng jìn	土	
增值	zēng zhí	土	
扎	zhā	扌	
扎实	zhā shi	扌	
炸	zhá	火	
炸弹	zhà dàn	火	
炸药	zhà yào	火	
债	zhài	亻	
占据	zhàn jù	⺊	
战场	zhàn chǎng	戈	
战略	zhàn lu:è	戈	
战术	zhàn shù	戈	
战友	zhàn yǒu	戈	
站台	zhàn tái	立	
章	Zhāng	立	
长短	cháng duǎn	长	
长假	cháng jià	长	
长久	cháng jiǔ	长	
长跑	cháng pǎo	长	
长远	cháng yuǎn	长	
掌声	zhǎng shēng	手	
账	zhàng	贝	
账户	zhàng hù	贝	
障碍	zhàng ài	阝	
招	zhāo	扌	
招聘	zhāo pìn	扌	
照样	zhào yàng	灬	
照耀	zhào yào	灬	
哲学	zhé xué	口	
这就是说	zhè jiù shì shuō	辶	
镇	zhèn	钅	
争夺	zhēng duó	亅	
整顿	zhěng dùn	攵	
整治	zhěng zhì	攵	
正当	zhèng dāng	止	
政策	zhèng cè	攵	
政党	zhèng dǎng	攵	
政权	zhèng quán	攵	
症状	zhèng zhuàng	疒	
之类	zhī lèi	丿	
支撑	zhī chēng	支	
支援	zhī yuán	支	
枝	zhī	木	
知名	zhī míng	矢	
织	zhī	纟	
直升机	zhí shēng jī	目	
职责	zhí zé	耳	
止	zhǐ	止	
只得	zhǐ dé	口	
只顾	zhǐ gù	口	
只管	zhǐ guǎn	口	
指定	zhǐ dìng	扌	
指数	zhǐ shù	扌	
指头	zhǐ tou	扌	
指着	zhǐzhe	扌	
至于	zhì yú	至	
治病	zhì bìng	氵	
智慧	zhì huì	日	
中等	zhōng děng	丨	
中华	Zhōng huá	丨	
中期	zhōng qī	丨	
中外	zhōng wài	丨	
忠心	zhōng xīn	心	
钟头	zhōng tóu	钅	
肿	zhǒng	⺼	
种种	zhǒng zhǒng	禾	
重建	chóng jiàn	里	
重组	chóng zǔ	里	
粥	yù	米	
珠宝	zhū bǎo	王	
诸位	zhū wèi	讠	
主持人	zhǔ chí rén	丶	
主角	zhǔ jué	丶	
主流	zhǔ liú	丶	
煮	zhǔ	灬	
住宅	zhù zhái	亻	
驻	zhù	马	
柱子	zhù zi	木	
祝愿	zhù yuàn	礻	
专用	zhuān yòng	一	
赚	zhuàn	贝	
赚钱	zhuàn qián	贝	
装备	zhuāng bèi	衣	
壮观	zhuàng guān	士	
追究	zhuī jiū	辶	
捉	zhuō	扌	
咨询	zī xún	口	
自来水	zì lái shuǐ	自	
自我	zì wǒ	自	
自学	zì xué	自	
自言自语	zì yán zì yǔ	自	
自在	zì zai	自	
宗教	zōng jiào	宀	
总部	zǒng bù	心	
总监	zǒng jiān	心	
总经理	zǒng jīng lǐ	心	
总量	zǒng liàng	心	
走私	zǒu sī	走	
奏	zòu	大	
租金	zū jīn	禾	
足	jù	足	
足以	zú yǐ	足	
族	zú	方	
祖父	zǔ fù	礻	
祖国	zǔ guó	礻	
祖母	zǔ mǔ	礻	
钻	zuàn	钅	
最佳	zuì jiā	曰	
最终	zuì zhōng	曰	
罪	zuì	罒	
罪恶	zuì è	罒	
作	zuō	亻	
作废	zuò fèi	亻	
作战	zuò zhàn	亻	
座谈会	zuò tán huì	广	
''';

const hsk79Str = '''
阿拉伯语	Ā lā bó yǔ	阝	
呵护	hē hù	口	
哎	āi	口	
哎呀	āi yā	口	
哀求	āi qiú	口	
唉	āi	口	
挨家挨户	āi jiā āi hù	扌	
癌	ái	疒	
癌症	ái zhèng	疒	
艾滋病	ài zī bìng	艹	
爱不释手	ài bù shì shǒu	爫	
爱理不理	ài lǐ bù lǐ	爫	
爱面子	ài miàn zi	爫	
爱惜	ài xī	爫	
碍事	ài shì	石	
安定	Ān dìng	宀	
安抚	ān fǔ	宀	
安眠药	ān mián yào	宀	
安宁	Ān níng	宀	
安稳	ān wěn	宀	
安心	ān xīn	宀	
安逸	ān yì	宀	
按键	àn jiàn	扌	
按理说	àn lǐ shuō	扌	
按说	àn shuō	扌	
案件	àn jiàn	木	
暗地里	àn dì li	日	
暗杀	àn shā	日	
暗中	àn zhōng	日	
昂贵	áng guì	日	
凹	āo	凵	
熬	āo	灬	
熬夜	áo yè	灬	
傲	ào	亻	
傲慢	ào màn	亻	
奥秘	ào mì	大	
奥运会	Aò yùn huì	大	
八卦	bā guà	八	
扒	bā	扌	
芭蕾	bā lěi	艹	
把柄	bǎ bǐng	扌	
把关	bǎ guān	扌	
把手	bǎ shǒu	扌	
靶子	bǎ zi	革	
坝	bà	土	
霸占	bà zhàn	雨	
巴不得	bā bu de	巳	
罢免	bà miǎn	罒	
罢休	bà xiū	罒	
掰	bāi	手	
白白	bái bái	白	
百分比	bǎi fēn bǐ	白	
百合	bǎi hé	白	
百科全书	bǎi kē quán shū	白	
柏树	bǎi shù	木	
摆放	bǎi fàng	扌	
摆平	bǎi píng	扌	
摆设	bǎi shè	扌	
拜会	bài huì	手	
拜见	bài jiàn	手	
拜年	bài nián	手	
拜托	bài tuō	手	
扳	bān	扌	
颁布	bān bù	页	
颁发	bān fā	页	
颁奖	bān jiǎng	页	
斑点	bān diǎn	文	
搬迁	bān qiān	扌	
板块	bǎn kuài	木	
办不到	bàn bu dào	力	
半边天	bàn biān tiān	十	
半场	bàn chǎng	十	
半岛	bàn dǎo	十	
半路	bàn lù	十	
半数	bàn shù	十	
半途而废	bàn tú ér fèi	十	
半信半疑	bàn xìn bàn yí	十	
半真半假	bàn zhēn bàn jiǎ	十	
伴	bàn	亻	
伴侣	bàn lǚ	亻	
伴随	bàn suí	亻	
伴奏	bàn zòu	亻	
拌	bàn	扌	
扮	bàn	扌	
帮手	bāng shǒu	巾	
绑	bǎng	纟	
绑架	bǎng jià	纟	
榜样	bǎng yàng	木	
棒球	bàng qiú	木	
磅	bàng	石	
包袱	bāo fu	勹	
包容	bāo róng	勹	
包扎	bāo zā	勹	
煲	bāo	火	
宝藏	bǎo zàng	宀	
宝库	bǎo kù	宀	
饱和	bǎo hé	饣	
饱满	bǎo mǎn	饣	
保管	bǎo guǎn	亻	
保姆	bǎo mǔ	亻	
保暖	bǎo nuǎn	亻	
保鲜	bǎo xiān	亻	
保修	bǎo xiū	亻	
保佑	bǎo yòu	亻	
保障	bǎo zhàng	亻	
保质期	bǎo zhì qī	亻	
保重	bǎo zhòng	亻	
堡垒	bǎo lěi	土	
报仇	bào chóu	扌	
报酬	bào chou	扌	
报废	bào fèi	扌	
报复	bào fù	扌	
报社	bào shè	扌	
报亭	bào tíng	扌	
报销	bào xiāo	扌	
抱负	bào fù	扌	
豹	bào	豸	
暴风骤雨	bào fēng zhòu yǔ	日	
暴利	bào lì	日	
暴躁	bào zào	日	
爆冷门	bào lěng mén	火	
爆满	bào mǎn	火	
爆竹	bào zhú	火	
卑鄙	bēi bǐ	十	
悲哀	bēi āi	心	
悲观	bēi guān	心	
悲欢离合	bēi huān lí hé	心	
悲痛	bēi tòng	心	
碑	bēi	石	
贝壳	bèi ké	贝	
备课	bèi kè	夂	
备受	bèi shòu	夂	
备用	bèi yòng	夂	
背面	bèi miàn	⺼	
背叛	bèi pàn	⺼	
背诵	bèi sòng	⺼	
被捕	bèi bǔ	衤	
奔	bēn	大	
奔波	bēn bō	大	
奔赴	bēn fù	大	
本分	běn fèn	木	
本能	běn néng	木	
本钱	běn qián	木	
本色	běn sè	木	
本性	běn xìng	木	
本意	běn yì	木	
本着	běn zhe	木	
笨蛋	bèn dàn	⺮	
笨重	bèn zhòng	⺮	
崩溃	bēng kuì	山	
绷	bēng	纟	
绷带	bēng dài	纟	
蹦	bèng	足	
逼近	bī jìn	辶	
逼迫	bī pò	辶	
逼真	bī zhēn	辶	
鼻涕	bí tì	鼻	
比比皆是	bǐ bǐ jiē shì	比	
比不上	bǐ bù shàng	比	
比起	bǐ qǐ	比	
比试	bǐ shì	比	
比喻	bǐ yù	比	
鄙视	bǐ shì	阝	
必不可少	bì bù kě shǎo	心	
必定	bì dìng	心	
弊病	bì bìng	廾	
弊端	bì duān	廾	
碧绿	bì lǜ	石	
壁画	bì huà	土	
避难	bì nàn	辶	
避暑	bì shǔ	辶	
边疆	biān jiāng	辶	
边界	biān jiè	辶	
边远	biān yuǎn	辶	
编号	biān hào	纟	
编剧	biān jù	纟	
编排	biān pái	纟	
编写	biān xiě	纟	
编造	biān zào	纟	
鞭策	biān cè	革	
鞭炮	biān pào	革	
贬值	biǎn zhí	贝	
变革	biàn gé	又	
变幻莫测	biàn huàn mò cè	又	
变迁	biàn qiān	又	
变异	biàn yì	又	
变质	biàn zhì	又	
便道	biàn dào	亻	
便饭	biàn fàn	亻	
便捷	biàn jié	亻	
便利店	biàn lì diàn	亻	
遍布	biàn bù	辶	
辨别	biàn bié	辛	
辨认	biàn rèn	辛	
辩	biàn	辛	
辩护	biàn hù	辛	
辩解	biàn jiě	辛	
辫子	biàn zi	辛	
标	biāo	木	
标榜	biāo bǎng	木	
标本	biāo běn	木	
标签	biāo qiān	木	
标示	biāo shì	木	
标语	biāo yǔ	木	
标致	Biāo zhì	木	
飙升	biāo shēng	风	
表白	biǎo bái	衣	
表决	biǎo jué	衣	
表率	biǎo shuài	衣	
表述	biǎo shù	衣	
表态	biǎo tài	衣	
表彰	biǎo zhāng	衣	
憋	biē	心	
别具匠心	bié jù jiàng xīn	刂	
别看	bié kàn	刂	
别扭	biè niu	刂	
别墅	bié shù	刂	
别说	bié shuō	刂	
别提了	bié tí le	刂	
别致	bié zhì	刂	
彬彬有礼	bīn bīn yǒu lǐ	彡	
滨海	Bīn hǎi	氵	
缤纷	bīn fēn	纟	
冰棍儿	bīng gùn r	冫	
冰山	bīng shān	冫	
丙	bǐng	一	
秉承	bǐng chéng	禾	
并非	bìng fēi	干	
并购	bìng gòu	干	
并列	bìng liè	干	
并行	bìng xíng	干	
病床	bìng chuáng	疒	
病症	bìng zhèng	疒	
拨	bō	扌	
拨款	bō kuǎn	扌	
拨通	bō tōng	扌	
波及	bō jí	氵	
波澜	bō lán	氵	
波涛	bō tāo	氵	
波折	bō zhé	氵	
剥	bāo	刂	
剥夺	bō duó	刂	
剥削	bō xuē	刂	
伯伯	bó bo	亻	
伯父	bó fù	亻	
伯母	bó mǔ	亻	
驳回	bó huí	马	
脖子	bó zi	⺼	
搏斗	bó dòu	扌	
补给	bǔ jǐ	衤	
补救	bǔ jiù	衤	
哺育	bǔ yù	口	
捕捉	bǔ zhuō	扌	
不耻下问	bù chǐ xià wèn	一	
不辞而别	bù cí ér bié	一	
不得而知	bù dé ér zhī	一	
不得已	bù dé yǐ	一	
不定	bù dìng	一	
不妨	bù fáng	一	
不服	bù fú	一	
不服气	bù fú qì	一	
不假思索	bù jiǎ sī suǒ	一	
不见得	bù jiàn de	一	
不解	bù jiě	一	
不经意	bù jīng yì	一	
不景气	bù jǐng qì	一	
不堪	bù kān	一	
不可避免	bù kě bì miǎn	一	
不可思议	bù kě sī yì	一	
不肯	bù kěn	一	
不了了之	bù liǎo liǎo zhī	一	
不理	bù lǐ	一	
不利于	bù lìyú	一	
不难	bù nán	一	
不平	bù píng	一	
不起眼	bù qǐ yǎn	一	
不容	bù róng	一	
不如说	bùrú shuō	一	
不慎	bù shèn	一	
不适	bù shì	一	
不算	bù suàn	一	
不同寻常	bù tóng xún cháng	一	
不为人知	bù wéi rén zhī	一	
不惜	bù xī	一	
不相上下	bù xiāng shàng xià	一	
不像话	bù xiàng huà	一	
不屑	bù xiè	一	
不懈	bù xiè	一	
不亚于	bù yà yú	一	
不已	bù yǐ	一	
不以为然	bù yǐ wéi rán	一	
不亦乐乎	bù yì lè hū	一	
不翼而飞	bù yì ér fēi	一	
不宜	bù yí	一	
不用说	bù yòng shuō	一	
不由得	bù yóu de	一	
不由自主	bù yóu zì zhǔ	一	
不予	bùyǔ	一	
不约而同	bù yuē ér tóng	一	
不正之风	bù zhèng zhī fēng	一	
不知	bù zhī	一	
不知不觉	bù zhī bù jué	一	
不准	bù zhǔn	一	
布局	bù jú	巾	
步伐	bù fá	止	
步入	bù rù	止	
步骤	bù zhòu	止	
部件	bù jiàn	阝	
部署	bù shǔ	阝	
猜谜	cāi mí	犭	
猜想	cāi xiǎng	犭	
才华	cái huá	扌	
财经	cái jīng	贝	
财力	cái lì	贝	
财物	cái wù	贝	
财务	cái wù	贝	
财政	cái zhèng	贝	
裁	cái	衣	
裁定	cái dìng	衣	
裁决	cái jué	衣	
采	cǎi	釆	
采集	cǎi jí	釆	
采矿	cǎi kuàng	釆	
彩电	cǎi diàn	彡	
彩虹	cǎi hóng	彡	
彩霞	cǎi xiá	彡	
菜市场	cài shì chǎng	艹	
参见	cān jiàn	厶	
参军	cān jūn	厶	
参谋	cān móu	厶	
参照	cān zhào	厶	
餐桌	cān zhuō	食	
残	cán	歹	
残留	cán liú	歹	
残缺	cán quē	歹	
残忍	cán rěn	歹	
惭愧	cán kuì	忄	
惨白	cǎn bái	忄	
惨痛	cǎn tòng	忄	
惨重	cǎn zhòng	忄	
灿烂	càn làn	火	
掺	chān	扌	
沧桑	cāng sāng	氵	
苍蝇	cāng ying	艹	
舱	cāng	舟	
藏匿	cáng nì	艹	
藏品	cáng pǐn	艹	
藏身	cáng shēn	艹	
操控	cāo kòng	扌	
操劳	cāo láo	扌	
操心	cāo xīn	扌	
槽	cáo	木	
草案	cǎo àn	艹	
草坪	cǎo píng	艹	
侧面	cè miàn	亻	
侧重	cè zhòng	亻	
测算	cè suàn	氵	
测验	cè yàn	氵	
层出不穷	céng chū bù qióng	尸	
蹭	cèng	足	
插手	chā shǒu	扌	
插图	chā tú	扌	
插嘴	chā zuǐ	扌	
查处	chá chǔ	木	
查明	chá míng	木	
查找	chá zhǎo	木	
茶道	chá dào	艹	
茶馆儿	chá guǎn r	艹	
察觉	chá jué	宀	
察看	chá kàn	宀	
诧异	chà yì	讠	
差错	chā cuò	工	
差额	chā é	工	
搀	chān	扌	
禅杖	chán zhàng	礻	
馋	chán	饣	
缠	chán	纟	
产	chǎn	亠	
产地	chǎn dì	亠	
产物	chǎn wù	亠	
产值	chǎn zhí	亠	
铲	chǎn	钅	
铲子	chǎn zi	钅	
阐述	chǎn shù	门	
颤抖	chàn dǒu	页	
猖狂	chāng kuáng	犭	
偿还	cháng huán	亻	
常理	cháng lǐ	巾	
常人	cháng rén	巾	
常态	cháng tài	巾	
常温	cháng wēn	巾	
嫦娥	Cháng é	女	
厂家	chǎng jiā	厂	
畅谈	chàng tán	日	
畅销	chàng xiāo	日	
倡议	chàng yì	亻	
敞开	chǎng kāi	攵	
抄袭	chāo xí	扌	
钞票	chāo piào	钅	
超标	chāo biāo	走	
超车	chāo chē	走	
超前	chāo qián	走	
超速	chāo sù	走	
朝代	cháo dài	月	
朝气蓬勃	zhāo qì péng bó	月	
朝三暮四	zhāo sān mù sì	月	
朝夕相处	zhāo xī xiāng chǔ	月	
朝着	cháo zhe	月	
嘲弄	cháo nòng	口	
嘲笑	cháo xiào	口	
吵嘴	chǎo zuǐ	口	
车道	chē dào	车	
车祸	chē huò	车	
车间	chē jiān	车	
车轮	chē lún	车	
车速	chē sù	车	
车位	chē wèi	车	
车厢	chē xiāng	车	
车型	chē xíng	车	
车轴	chē zhóu	车	
扯	chě	扌	
彻夜	chè yè	彳	
撤	chè	扌	
撤换	chè huàn	扌	
沉甸甸	chén diàn diàn	氵	
沉淀	chén diàn	氵	
沉浸	chén jìn	氵	
沉闷	chén mèn	氵	
沉迷	chén mí	氵	
沉思	chén sī	氵	
沉稳	chén wěn	氵	
沉着	chén zhuó	氵	
陈旧	chén jiù	阝	
陈列	chén liè	阝	
陈述	chén shù	阝	
衬托	chèn tuō	衤	
趁	chèn	走	
趁机	chèn jī	走	
趁早	chèn zǎo	走	
趁着	chènzhe	走	
称呼	chēng hu	禾	
称作	chēng zuò	禾	
成才	chéng cái	戈	
成家	chéng jiā	戈	
成年	chéng nián	戈	
成千上万	chéng qiān shàng wàn	戈	
成群结队	chéng qún jié duì	戈	
成天	chéng tiān	戈	
成问题	chéng wèn tí	戈	
成型	chéng xíng	戈	
呈现	chéng xiàn	口	
承包	chéng bāo	手	
承载	chéng zài	手	
诚恳	chéng kěn	讠	
诚心诚意	chéng xīn chéng yì	讠	
诚意	chéng yì	讠	
诚挚	chéng zhì	讠	
城墙	chéng qiáng	土	
乘人之危	chéng rén zhī wēi	丿	
惩处	chéng chǔ	心	
惩罚	chéng fá	心	
澄清	chéng qīng	氵	
橙汁	chéng zhī	木	
逞能	chěng néng	辶	
逞强	chěng qiáng	辶	
秤	chēng	禾	
吃不上	chī bu shàng	口	
吃喝玩乐	chī hē wán lè	口	
吃苦	chī kǔ	口	
吃亏	chī kuī	口	
痴呆	chī dāi	疒	
痴迷	chī mí	疒	
痴心	chī xīn	疒	
池塘	chí táng	氵	
驰名	chí míng	马	
迟迟	chí chí	辶	
迟疑	chí yí	辶	
迟早	chí zǎo	辶	
持	chí	扌	
持久	chí jiǔ	扌	
持之以恒	chí zhī yǐ héng	扌	
尺度	chǐ dù	尸	
耻辱	chǐ rǔ	耳	
耻笑	chǐ xiào	耳	
赤字	chì zì	赤	
翅膀	chì bǎng	羽	
充	chōng	儿	
充当	chōng dāng	儿	
充沛	chōng pèi	儿	
充实	chōng shí	儿	
冲刺	chōng cì	冫	
冲浪	chōng làng	冫	
冲洗	chōng xǐ	冫	
冲撞	chōng zhuàng	冫	
崇高	chóng gāo	山	
崇尚	chóng shàng	山	
宠	chǒng	宀	
宠爱	chǒng ài	宀	
抽签	chōu qiān	扌	
抽屉	chōu ti	扌	
抽象	chōu xiàng	扌	
仇	Qiú	亻	
仇恨	chóu hèn	亻	
仇人	chóu rén	亻	
愁眉苦脸	chóu méi kǔ liǎn	心	
稠	chóu	禾	
稠密	chóu mì	禾	
筹	chóu	⺮	
筹办	chóu bàn	⺮	
筹备	chóu bèi	⺮	
筹措	chóu cuò	⺮	
筹划	chóu huà	⺮	
筹集	chóu jí	⺮	
筹码	chóu mǎ	⺮	
丑恶	chǒu è	一	
丑陋	chǒu lòu	一	
丑闻	chǒu wén	一	
瞅	chǒu	目	
出版社	chū bǎn shè	凵	
出厂	chū chǎng	凵	
出丑	chū chǒu	凵	
出道	chū dào	凵	
出发点	chū fā diǎn	凵	
出风头	chū fēng tou	凵	
出境	chū jìng	凵	
出局	chū jú	凵	
出具	chū jù	凵	
出口成章	chū kǒu chéng zhāng	凵	
出卖	chū mài	凵	
出毛病	chū máo bìng	凵	
出难题	chū nán tí	凵	
出人意料	chū rén yì liào	凵	
出任	chū rèn	凵	
出山	chū shān	凵	
出身	chū shēn	凵	
出示	chū shì	凵	
出手	chū shǒu	凵	
出头	chū tóu	凵	
出土	chū tǔ	凵	
出息	chū xī	凵	
出血	chū xuè	凵	
出演	chū yǎn	凵	
出洋相	chū yáng xiàng	凵	
出游	chū yóu	凵	
出众	chū zhòng	凵	
出主意	chū zhǔ yi	凵	
出资	chū zī	凵	
出自	chū zì	凵	
出走	chū zǒu	凵	
初次	chū cì	刀	
初衷	chū zhōng	刀	
除此之外	chú cǐ zhī wài	阝	
除去	chú qù	阝	
除外	chú wài	阝	
储备	chǔ bèi	亻	
储蓄	chǔ xù	亻	
处方	chǔ fāng	夂	
处境	chǔ jìng	夂	
处置	chǔ zhì	夂	
触动	chù dòng	角	
触犯	chù fàn	角	
触觉	chù jué	角	
触摸	chù mō	角	
触目惊心	chù mù jīng xīn	角	
揣	chuāi	扌	
揣测	chuǎi cè	扌	
揣摩	chuǎi mó	扌	
踹	chuài	足	
川流不息	chuān liú bù xī	川	
穿过	chuān guò	穴	
穿小鞋	chuān xiǎo xié	穴	
穿越	chuān yuè	穴	
穿着	chuān zhuó	穴	
传承	chuán chéng	亻	
传记	zhuàn jì	亻	
传奇	chuán qí	亻	
传染	chuán rǎn	亻	
传染病	chuán rǎn bìng	亻	
传人	chuán rén	亻	
传授	chuán shòu	亻	
传闻	chuán wén	亻	
船舶	chuán bó	舟	
船桨	chuán jiǎng	舟	
喘	chuǎn	口	
喘息	chuǎn xī	口	
串门	chuàn mén	丨	
床位	chuáng wèi	广	
幢	chuáng	巾	
创	chuàng	刂	
创伤	chuāng shāng	刂	
创始人	chuàng shǐ rén	刂	
吹了	chuī le	口	
吹牛	chuī niú	口	
吹捧	chuī pěng	口	
垂	chuí	土	
垂头丧气	chuí tóu sàng qì	土	
捶	chuí	扌	
锤子	chuí zi	钅	
纯粹	chún cuì	纟	
纯洁	chún jié	纟	
纯朴	chún pǔ	纟	
醇厚	chún hòu	酉	
蠢	chǔn	虫	
戳	chuō	戈	
绰号	chuò hào	纟	
瓷	cí	瓦	
瓷器	cí qì	瓦	
慈善	cí shàn	心	
慈祥	cí xiáng	心	
辞	cí	舌	
辞呈	cí chéng	舌	
辞去	cí qù	舌	
辞退	cí tuì	舌	
磁带	cí dài	石	
磁卡	cí kǎ	石	
磁盘	cí pán	石	
此起彼伏	cǐ qǐ bǐ fú	止	
次日	cì rì	欠	
伺候	cì hou	亻	
伺机	sì jī	亻	
刺耳	cì ěr	刂	
刺骨	cì gǔ	刂	
刺绣	cì xiù	刂	
赐	cì	贝	
赐教	cì jiào	贝	
匆匆	cōng cōng	勹	
匆忙	cōng máng	勹	
葱	cōng	艹	
从今以后	cóng jīn yǐ hòu	人	
从来不	cóng lái bù	人	
从容	cóng róng	人	
从容不迫	cóng róng bù pò	人	
从头	cóng tóu	人	
从未	cóng wèi	人	
从业	cóng yè	人	
从早到晚	cóng zǎo dào wǎn	人	
丛林	cóng lín	一	
凑	còu	冫	
凑合	còu he	冫	
凑巧	còu qiǎo	冫	
粗暴	cū bào	米	
粗糙	cū cāo	米	
粗略	cū lu:è	米	
粗鲁	cū lǔ	米	
粗心大意	cū xīn dà yì	米	
促成	cù chéng	亻	
簇拥	cù yōng	⺮	
窜	cuàn	穴	
催	cuī	亻	
催促	cuī cù	亻	
催眠	cuī mián	亻	
摧毁	cuī huǐ	扌	
脆弱	cuì ruò	⺼	
翠绿	cuì lǜ	羽	
存放	cún fàng	子	
存心	cún xīn	子	
存折	cún zhé	子	
搓	cuō	扌	
磋商	cuō shāng	石	
挫折	cuò zhé	扌	
措手不及	cuò shǒu bù jí	扌	
错别字	cuò bié zì	钅	
错觉	cuò jué	钅	
错位	cuò wèi	钅	
错综复杂	cuò zōng fù zá	钅	
搭乘	dā chéng	扌	
搭建	dā jiàn	扌	
达标	dá biāo	辶	
答辩	dá biàn	⺮	
打岔	dǎ chà	扌	
打倒	dǎ dǎo	扌	
打盹儿	dǎ dǔn r	扌	
打交道	dǎ jiāo dào	扌	
打搅	dǎ jiǎo	扌	
打捞	dǎ lāo	扌	
打量	dǎ liang	扌	
打猎	dǎ liè	扌	
打磨	dǎ mó	扌	
打通	dǎ tōng	扌	
打仗	dǎ zhàng	扌	
打招呼	dǎ zhāo hu	扌	
大包大揽	dà bāo dà lǎn	大	
大笔	dàbǐ	大	
大臣	dà chén	大	
大吃一惊	dà chī yī jīng	大	
大大咧咧	dà dà liē liē	大	
大地	dà dì	大	
大队	dà duì	大	
大幅度	dà fú dù	大	
大公无私	dà gōng wú sī	大	
大家庭	dà jiā tíng	大	
大街小巷	dà jiē xiǎo xiàng	大	
大惊小怪	dà jīng xiǎo guài	大	
大局	dà jú	大	
大款	dà kuǎn	大	
大面积	dà miàn jī	大	
大名鼎鼎	dà míng dǐng dǐng	大	
大模大样	dà mú dà yàng	大	
大棚	dà péng	大	
大片	dà piàn	大	
大气	dà qì	大	
大厦	dà shà	大	
大数据	dà shù jù	大	
大肆	dà sì	大	
大体	dà tǐ	大	
大体上	dà tǐ shàng	大	
大同小异	dà tóng xiǎo yì	大	
大腕儿	dà wàn r	大	
大选	dà xuǎn	大	
大雁	dà yàn	大	
大意	dà yì	大	
大有可为	dà yǒu kě wéi	大	
大宗	dà zōng	大	
歹徒	dǎi tú	歹	
逮	dǎi	辶	
逮捕	dài bǔ	辶	
代号	dài hào	亻	
代理人	dài lǐ rén	亻	
代言人	dài yán rén	亻	
带队	dài duì	巾	
带路	dài lù	巾	
带头	dài tóu	巾	
带头人	dài tóu rén	巾	
怠工	dài gōng	心	
怠慢	dài màn	心	
单薄	dān bó	丷	
单边	dān biān	丷	
单方面	dān fāng miàn	丷	
单身	dān shēn	丷	
担	dān	扌	
担当	dān dāng	扌	
担负	dān fù	扌	
担子	dàn zi	扌	
耽搁	dān ge	耳	
耽误	dān wu	耳	
胆怯	dǎn qiè	⺼	
胆子	dǎn zi	⺼	
但愿	dàn yuàn	亻	
诞辰	dàn chén	讠	
弹性	tán xìng	弓	
淡化	dàn huà	氵	
淡季	dàn jì	氵	
蛋白质	dàn bái zhì	虫	
当即	dāng jí	⺌	
当今	dāng jīn	⺌	
当面	dāng miàn	⺌	
当日	dāng rì	⺌	
当事人	dāng shì rén	⺌	
当晚	dāng wǎn	⺌	
当务之急	dāng wù zhī jí	⺌	
当下	dāng xià	⺌	
当心	dāng xīn	⺌	
当着	dāng zhe	⺌	
当真	dàng zhēn	⺌	
当之无愧	dāng zhī wú kuì	⺌	
当众	dāng zhòng	⺌	
荡漾	dàng yàng	艹	
档次	dàng cì	木	
导弹	dǎo dàn	寸	
导航	dǎo háng	寸	
导火索	dǎo huǒ suǒ	寸	
导师	dǎo shī	寸	
导向	dǎo xiàng	寸	
岛屿	dǎo yǔ	山	
捣乱	dǎo luàn	扌	
到头来	dào tóu lái	刂	
到位	dào wèi	刂	
倒计时	dào jì shí	亻	
倒卖	dǎo mài	亻	
倒霉	dǎo méi	亻	
倒数	dào shǔ	亻	
倒塌	dǎo tā	亻	
倒下	dǎo xià	亻	
悼念	dào niàn	忄	
盗	dào	皿	
盗窃	dào qiè	皿	
道具	dào jù	辶	
稻草	dào cǎo	禾	
德	Dé	彳	
地步	dì bù	土	
地道	dì dào	土	
地段	dì duàn	土	
地理	dì lǐ	土	
地毯	dì tǎn	土	
地下水	dì xià shuǐ	土	
地狱	dì yù	土	
地域	dì yù	土	
地质	dì zhì	土	
得不偿失	dé bù cháng shī	彳	
得当	dé dàng	彳	
得力	dé lì	彳	
得失	dé shī	彳	
得手	dé shǒu	彳	
得体	dé tǐ	彳	
得天独厚	dé tiān dú hòu	彳	
得益于	dé yì yú	彳	
得意扬扬	dé yì yáng yáng	彳	
得知	dé zhī	彳	
得罪	dé zuì	彳	
灯笼	dēng lóng	火	
灯泡	dēng pào	火	
登机	dēng jī	癶	
登陆	dēng lù	癶	
蹬	dēng	足	
凳子	dèng zi	几	
瞪	dèng	目	
低调	dī diào	亻	
低估	dī gū	亻	
低谷	dī gǔ	亻	
低价	dī jià	亻	
低迷	dī mí	亻	
低碳	dī tàn	亻	
低下	dī xià	亻	
堤	dī	土	
堤坝	dī bà	土	
笛子	dí zi	⺮	
底层	dǐ céng	广	
底线	dǐ xiàn	广	
底蕴	dǐ yùn	广	
底子	dǐ zi	广	
抵触	dǐ chù	扌	
抵挡	dǐ dǎng	扌	
抵消	dǐ xiāo	扌	
抵押	dǐ yā	扌	
抵御	dǐ yù	扌	
抵制	dǐ zhì	扌	
弟子	dì zǐ	弓	
帝国	dì guó	巾	
帝国主义	dì guó zhǔ yì	巾	
递交	dì jiāo	辶	
第一手	dì yī shǒu	⺮	
第一线	dì yī xiàn	⺮	
颠倒	diān dǎo	页	
颠覆	diān fù	页	
巅峰	diān fēng	山	
典范	diǎn fàn	八	
点火	diǎn huǒ	灬	
点击率	diǎn jī lǜ	灬	
点评	diǎn píng	灬	
点心	diǎn xin	灬	
点缀	diǎn zhuì	灬	
点子	diǎn zi	灬	
电报	diàn bào	曰	
电铃	diàn líng	曰	
电网	diàn wǎng	曰	
电线	diàn xiàn	曰	
电信	diàn xìn	曰	
电讯	diàn xùn	曰	
垫	diàn	土	
垫底	diàn dǐ	土	
垫子	diàn zi	土	
惦记	diàn jì	忄	
淀粉	diàn fěn	氵	
奠定	diàn dìng	大	
殿堂	diàn táng	殳	
刁难	diāo nàn	刁	
叼	diāo	口	
雕	diāo	隹	
雕刻	diāo kè	隹	
雕塑	diāo sù	隹	
吊销	diào xiāo	口	
钓鱼	diào yú	钅	
调度	diào dù	讠	
调侃	tiáo kǎn	讠	
调控	tiáo kòng	讠	
调料	tiáo liào	讠	
调试	tiáo shì	讠	
掉队	diào duì	扌	
掉头	diào tóu	扌	
爹	diē	父	
迭起	dié qǐ	辶	
叠	dié	又	
丁	Dīng	一	
叮嘱	dīng zhǔ	口	
盯	dīng	目	
钉	dīng	钅	
钉子	dīng zi	钅	
顶多	dǐng duō	页	
顶级	dǐng jí	页	
顶尖	dǐng jiān	页	
订单	dìng dān	讠	
订购	dìng gòu	讠	
订婚	dìng hūn	讠	
订立	dìng lì	讠	
定金	dìng jīn	宀	
定居	dìng jū	宀	
定论	dìng lùn	宀	
定为	dìng wèi	宀	
定向	dìng xiàng	宀	
定心丸	dìng xīn wán	宀	
定义	dìng yì	宀	
定做	dìng zuò	宀	
丢掉	diū diào	一	
丢脸	diū liǎn	一	
丢弃	diū qì	一	
丢人	diū rén	一	
丢失	diū shī	一	
东奔西走	dōng bēn xī zǒu	一	
东道主	dōng dào zhǔ	一	
东张西望	dōng zhāng xī wàng	一	
董事	dǒng shì	艹	
董事会	dǒng shì huì	艹	
董事长	dǒng shì zhǎng	艹	
懂事	dǒng shì	忄	
动不动	dòng bu dòng	力	
动弹	dòng tan	力	
动荡	dòng dàng	力	
动感	dòng gǎn	力	
动工	dòng gōng	力	
动静	dòng jìng	力	
动脉	dòng mài	力	
动身	dòng shēn	力	
动听	dòng tīng	力	
动向	dòng xiàng	力	
动用	dòng yòng	力	
冻结	dòng jié	冫	
栋	dòng	木	
栋梁	dòng liáng	木	
都会	dū huì	阝	
兜	dōu	儿	
兜儿	dōu r	儿	
兜售	dōu shòu	儿	
抖	dǒu	扌	
陡	dǒu	阝	
斗	Dǒu	斗	
斗志	dòu zhì	斗	
豆浆	dòu jiāng	豆	
豆子	dòu zi	豆	
逗	dòu	辶	
督促	dū cù	目	
独	dú	犭	
独唱	dú chàng	犭	
独家	dú jiā	犭	
独立自主	dú lì zì zhǔ	犭	
独身	dú shēn	犭	
独一无二	dú yī wú èr	犭	
堵塞	dǔ sè	土	
妒忌	dù jì	女	
杜绝	dù jué	木	
度假	dù jià	广	
渡过	dù guò	氵	
端正	duān zhèng	立	
短缺	duǎn quē	矢	
短暂	duǎn zàn	矢	
段落	duàn luò	殳	
断定	duàn dìng	斤	
断断续续	duàn duàn xù xù	斤	
断裂	duàn liè	斤	
堆砌	duī qì	土	
队形	duì xíng	阝	
对白	duì bái	寸	
对策	duì cè	寸	
对称	duì chèn	寸	
对得起	duì de qǐ	寸	
对联	duì lián	寸	
对弈	duì yì	寸	
对照	duì zhào	寸	
对峙	duì zhì	寸	
对准	duì zhǔn	寸	
兑换	duì huàn	儿	
兑现	duì xiàn	儿	
敦促	dūn cù	攵	
敦厚	dūn hòu	攵	
炖	dùn	火	
顿时	dùn shí	页	
多边	duō biān	夕	
多功能	duō gōng néng	夕	
多亏	duō kuī	夕	
多劳多得	duō láo duō dé	夕	
多年来	duō nián lái	夕	
多心	duō xīn	夕	
多余	duō yú	夕	
多元	duō yuán	夕	
哆嗦	duō suo	口	
夺冠	duó guàn	大	
夺魁	duó kuí	大	
躲避	duǒ bì	身	
躲藏	duǒ cáng	身	
堕落	duò luò	土	
舵手	duò shǒu	舟	
讹诈	é zhà	讠	
俄语	É yǔ	亻	
鹅	é	鸟	
额外	é wài	页	
厄运	è yùn	厂	
恶	ě	心	
恶化	è huà	心	
恶劣	è liè	心	
恶性	è xìng	心	
恶意	è yì	心	
掠夺	lu:è duó	扌	
略	lu:è	田	
略微	lu:è wēi	田	
遏制	è zhì	辶	
鳄鱼	è yú	鱼	
恩赐	ēn cì	心	
恩惠	ēn huì	心	
恩情	ēn qíng	心	
恩怨	ēn yuàn	心	
而已	ér yǐ	而	
耳光	ěr guāng	耳	
耳目一新	ěr mù yī xīn	耳	
耳熟能详	ěr shú néng xiáng	耳	
耳闻目睹	ěr wén mù dǔ	耳	
二手车	èr shǒu chē	二	
二氧化碳	èr yǎng huà tàn	二	
发布会	fā bù huì	又	
发财	fā cái	又	
发愁	fā chóu	又	
发电机	fā diàn jī	又	
发抖	fā dǒu	又	
发愤图强	fā fèn tú qiáng	又	
发光	fā guāng	又	
发火	fā huǒ	又	
发酵	fā jiào	又	
发掘	fā jué	又	
发愣	fā lèng	又	
发脾气	fā pí qì	又	
发起人	fā qǐ rén	又	
发热	fā rè	又	
发誓	fā shì	又	
发泄	fā xiè	又	
发型	fà xíng	又	
发扬	fā yáng	又	
发扬光大	fā yáng guāng dà	又	
发育	fā yù	又	
发源地	fā yuán dì	又	
发作	fā zuò	又	
阀门	fá mén	门	
帆	fān	巾	
帆船	fān chuán	巾	
翻番	fān fān	羽	
翻来覆去	fān lái fù qù	羽	
翻天覆地	fān tiān fù dì	羽	
凡	fán	几	
烦闷	fán mèn	火	
烦恼	fán nǎo	火	
烦躁	fán zào	火	
繁华	fán huá	糸	
繁忙	fán máng	糸	
繁体字	fán tǐ zì	糸	
繁重	fán zhòng	糸	
反驳	fǎn bó	又	
反差	fǎn chā	又	
反常	fǎn cháng	又	
反弹	fǎn tán	又	
反倒	fǎn dào	又	
反感	fǎn gǎn	又	
反过来	fǎn guo lái	又	
反击	fǎn jī	又	
反馈	fǎn kuì	又	
反面	fǎn miàn	又	
反省	fǎn xǐng	又	
反思	fǎn sī	又	
返还	fǎn huán	辶	
犯愁	fàn chóu	犭	
泛滥	fàn làn	氵	
饭碗	fàn wǎn	饣	
范畴	fàn chóu	艹	
贩卖	fàn mài	贝	
方方面面	fāng fāng miàn miàn	方	
方向盘	fāng xiàng pán	方	
方言	Fāng yán	方	
防盗	fáng dào	阝	
防盗门	fáng dào mén	阝	
防护	fáng hù	阝	
防火墙	fáng huǒ qiáng	阝	
防卫	fáng wèi	阝	
防汛	fáng xùn	阝	
防疫	fáng yì	阝	
防御	fáng yù	阝	
妨碍	fáng ài	女	
妨害	fáng hài	女	
房地产	fáng dì chǎn	户	
仿	fǎng	亻	
仿制	fǎng zhì	亻	
访谈	fǎng tán	讠	
纺织	fǎng zhī	纟	
放过	fàng guò	攵	
放水	fàng shuǐ	攵	
放肆	fàng sì	攵	
放映	fàng yìng	攵	
放置	fàng zhì	攵	
放纵	fàng zòng	攵	
飞速	fēi sù	飞	
飞往	fēi wǎng	飞	
飞翔	fēi xiáng	飞	
飞跃	fēi yuè	飞	
非得	fēi děi	非	
非法	fēi fǎ	非	
非凡	fēi fán	非	
非金属	fēi jīn shǔ	非	
绯闻	fēi wén	纟	
肥料	féi liào	⺼	
肥胖	féi pàng	⺼	
肥沃	féi wò	⺼	
肥皂	féi zào	⺼	
诽谤	fěi bàng	讠	
废	fèi	广	
废除	fèi chú	广	
废话	fèi huà	广	
废品	fèi pǐn	广	
废寝忘食	fèi qǐn wàng shí	广	
废物	fèi wù	广	
废墟	fèi xū	广	
沸沸扬扬	fèi fèi yáng yáng	氵	
沸腾	fèi téng	氵	
费劲	fèi jìn	贝	
分辨	fēn biàn	刀	
分寸	fēn cun	刀	
分担	fēn dān	刀	
分割	fēn gē	刀	
分红	fēn hóng	刀	
分化	fēn huà	刀	
分量	fēn liàng	刀	
分泌	fēn mì	刀	
分明	fēn míng	刀	
分歧	fēn qí	刀	
分外	fèn wài	刀	
分赃	fēn zāng	刀	
分支	fēn zhī	刀	
吩咐	fēn fù	口	
芬芳	fēn fāng	艹	
氛围	fēn wéi	气	
坟	fén	土	
坟墓	fén mù	土	
焚烧	fén shāo	火	
粉	fěn	米	
粉丝	fěn sī	米	
粉碎	fěn suì	米	
份额	fèn é	亻	
奋力	fèn lì	大	
奋勇	fèn yǒng	大	
粪	fèn	米	
粪便	fèn biàn	米	
丰富多彩	fēng fù duō cǎi	丨	
丰厚	fēng hòu	丨	
丰满	Fēng mǎn	丨	
丰盛	fēng shèng	丨	
丰硕	fēng shuò	丨	
风波	fēng bō	风	
风采	fēng cǎi	风	
风餐露宿	fēng cān lù sù	风	
风范	fēng fàn	风	
风风雨雨	fēng fēng yǔ yǔ	风	
风和日丽	fēng hé rì lì	风	
风浪	fēng làng	风	
风力	fēng lì	风	
风流	fēng liú	风	
风貌	fēng mào	风	
风气	fēng qì	风	
风情	fēng qíng	风	
风趣	fēng qù	风	
风沙	fēng shā	风	
风尚	fēng shàng	风	
风水	fēng shuǐ	风	
风味	fēng wèi	风	
风雨	fēng yǔ	风	
风云	fēng yún	风	
风筝	fēng zhēng	风	
封顶	fēng dǐng	寸	
封建	fēng jiàn	寸	
封面	fēng miàn	寸	
封锁	fēng suǒ	寸	
疯子	fēng zi	疒	
峰回路转	fēng huí lù zhuǎn	山	
蜂蜜	fēng mì	虫	
逢	féng	辶	
讽刺	fěng cì	讠	
凤凰	Fèng huáng	几	
缝	féng	纟	
缝合	féng hé	纟	
否决	fǒu jué	口	
孵化	fū huà	子	
敷	fū	攵	
扶持	fú chí	扌	
服饰	fú shì	月	
服务器	fú wù qì	月	
服用	fú yòng	月	
俘获	fú huò	亻	
俘虏	fú lǔ	亻	
浮力	fú lì	氵	
浮现	fú xiàn	氵	
浮躁	fú zào	氵	
福气	fú qi	礻	
辐射	fú shè	车	
抚摸	fǔ mō	扌	
抚恤	fǔ xù	扌	
抚养	fǔ yǎng	扌	
抚养费	fǔ yǎng fèi	扌	
斧子	fǔ zi	斤	
俯首	fǔ shǒu	亻	
辅导	fǔ dǎo	车	
腐败	fǔ bài	肉	
腐化	fǔ huà	肉	
腐烂	fǔ làn	肉	
腐蚀	fǔ shí	肉	
腐朽	fǔ xiǔ	肉	
付费	fù fèi	亻	
付款	fù kuǎn	亻	
负面	fù miàn	贝	
负有	fù yǒu	贝	
附	fù	阝	
附带	fù dài	阝	
附和	fù hè	阝	
附加	fù jiā	阝	
附属	fù shǔ	阝	
复查	fù chá	夊	
复发	fù fā	夊	
复合	fù hé	夊	
复活	fù huó	夊	
复兴	Fù xīng	夊	
复原	fù yuán	夊	
赴	fù	走	
副作用	fù zuò yòng	刂	
富含	fù hán	宀	
富豪	fù háo	宀	
富强	fù qiáng	宀	
富翁	fù wēng	宀	
富裕	Fù yù	宀	
富足	fù zú	宀	
赋予	fù yǔ	贝	
腹部	fù bù	⺼	
腹泻	fù xiè	⺼	
覆盖	fù gài	覀	
改版	gǎi bǎn	攵	
改编	gǎi biān	攵	
改动	gǎi dòng	攵	
改革开放	gǎi gé kāi fàng	攵	
改良	gǎi liáng	攵	
改名	gǎi míng	攵	
改日	gǎi rì	攵	
改为	gǎi wéi	攵	
改邪归正	gǎi xié guī zhèng	攵	
钙	gài	钅	
盖子	gài zi	皿	
概况	gài kuàng	木	
概率	gài lǜ	木	
概论	gài lùn	木	
甘心	gān xīn	甘	
肝脏	gān zàng	⺼	
尴尬	gān gà	尢	
赶赴	gǎn fù	走	
赶往	gǎn wǎng	走	
敢情	gǎn qing	攵	
感	gǎn	心	
感触	gǎn chù	心	
感恩	gǎn ēn	心	
感激	gǎn jī	心	
感慨	gǎn kǎi	心	
感染	gǎn rǎn	心	
感染力	gǎn rǎn lì	心	
感叹	gǎn tàn	心	
感性	gǎn xìng	心	
干部	gàn bù	十	
干戈	gān gē	十	
干旱	gān hàn	十	
干事	gàn shi	十	
干燥	gān zào	十	
刚毅	gāng yì	刂	
杠铃	gàng líng	木	
纲领	gāng lǐng	纟	
纲要	gāng yào	纟	
缸	gāng	缶	
钢	gāng	钅	
港	Gǎng	氵	
高昂	gāo áng	高	
高傲	gāo ào	高	
高超	gāo chāo	高	
高低	gāo dī	高	
高调	gāo diào	高	
高额	gāo é	高	
高尔夫球	gāo ěr fū qiú	高	
高峰期	gāo fēng qī	高	
高贵	gāo guì	高	
高空	gāo kōng	高	
高龄	gāo líng	高	
高明	Gāo míng	高	
高山	gāo shān	高	
高效	gāo xiào	高	
高新技术	gāo xīn jì shù	高	
高血压	gāo xuè yā	高	
高压	gāo yā	高	
高雅	gāo yǎ	高	
高涨	gāo zhǎng	高	
搞鬼	gǎo guǐ	扌	
搞笑	gǎo xiào	扌	
告	gào	口	
告辞	gào cí	口	
告诫	gào jiè	口	
告示	gào shi	口	
告知	gào zhī	口	
告状	gào zhuàng	口	
戈壁	Gē bì	戈	
胳膊	gē bo	⺼	
鸽子	gē zi	鸟	
割	gē	刂	
搁	gē	扌	
搁浅	gē qiǎn	扌	
搁置	gē zhì	扌	
歌剧	gē jù	欠	
歌颂	gē sòng	欠	
歌舞	gē wǔ	欠	
歌咏	gē yǒng	欠	
革命	gé mìng	革	
格	gé	木	
格格不入	gé gé bù rù	木	
格局	gé jú	木	
格式	gé shì	木	
隔阂	gé hé	阝	
隔离	gé lí	阝	
个案	gè àn	丨	
个头儿	gè tóu r	丨	
各奔前程	gè bèn qián chéng	口	
各式各样	gè shì gè yàng	口	
根基	gēn jī	木	
根深蒂固	gēn shēn dì gù	木	
根源	gēn yuán	木	
根治	gēn zhì	木	
跟不上	gēn bu shàng	足	
跟上	gēn shàng	足	
跟踪	gēn zōng	足	
耕地	gēng dì	耒	
耿直	gěng zhí	耳	
更改	gēng gǎi	曰	
更衣室	gēng yī shì	曰	
工地	gōng dì	工	
工会	gōng huì	工	
工科	gōng kē	工	
工商界	gōng shāng jiè	工	
工序	gōng xù	工	
工整	gōng zhěng	工	
工作量	gōng zuò liàng	工	
弓	Gōng	弓	
公安局	gōng ān jú	八	
公车	gōng chē	八	
公道	gōng dào	八	
公费	gōng fèi	八	
公共场所	gōng gòng chǎng suǒ	八	
公关	gōng guān	八	
公函	gōng hán	八	
公积金	gōng jī jīn	八	
公开信	gōng kāi xìn	八	
公款	gōng kuǎn	八	
公立	gōng lì	八	
公墓	gōng mù	八	
公仆	gōng pú	八	
公顷	gōng qǐng	八	
公然	gōng rán	八	
公示	gōng shì	八	
公事	gōng shì	八	
公务	gōng wù	八	
公益	gōng yì	八	
公益性	gōngyì xìng	八	
公用	gōng yòng	八	
公寓	gōng yù	八	
公约	gōng yuē	八	
公证	gōng zhèng	八	
公职	gōng zhí	八	
功	gōng	力	
功臣	gōng chén	力	
功底	gōng dǐ	力	
功劳	gōng láo	力	
功力	gōng lì	力	
功率	gōng lǜ	力	
功效	gōng xiào	力	
攻	gōng	攵	
攻读	gōng dú	攵	
攻关	gōng guān	攵	
供	gōng	亻	
供不应求	gōng bù yìng qiú	亻	
供奉	gòng fèng	亻	
供暖	gōng nuǎn	亻	
供求	gōng qiú	亻	
宫殿	gōng diàn	宀	
宫廷	gōng tíng	宀	
恭维	gōng wei	⺗	
恭喜	gōng xǐ	⺗	
拱	gǒng	扌	
共鸣	gòng míng	八	
共识	gòng shí	八	
共同体	gòng tóng tǐ	八	
共性	gòng xìng	八	
勾	Gōu	勹	
勾画	gōu huà	勹	
勾结	gōu jié	勹	
钩	gōu	钅	
钩子	gōu zi	钅	
构思	gòu sī	木	
构想	gòu xiǎng	木	
购	gòu	贝	
够呛	gòu qiàng	夕	
估算	gū suàn	亻	
孤单	gū dān	子	
孤立	gū lì	子	
孤零零	gū líng líng	子	
孤陋寡闻	gū lòu guǎ wén	子	
沽名钓誉	gū míng diào yù	氵	
辜负	gū fù	辛	
古董	gǔ dǒng	口	
古怪	gǔ guài	口	
古迹	gǔ jì	口	
古今中外	gǔ jīn zhōng wài	口	
古朴	gǔ pǔ	口	
古人	gǔ rén	口	
股份	gǔ fèn	⺼	
股民	gǔ mín	⺼	
股市	gǔ shì	⺼	
骨干	gǔ gàn	骨	
骨气	gǔ qì	骨	
骨折	gǔ zhé	骨	
鼓动	gǔ dòng	鼓	
鼓舞	gǔ wǔ	鼓	
固然	gù rán	囗	
固执	gù zhí	囗	
故	gù	攵	
顾不得	gù bu de	页	
顾不上	gù bu shàng	页	
顾及	gù jí	页	
顾虑	gù lǜ	页	
顾全大局	gù quán dà jú	页	
雇	gù	隹	
雇佣	gù yōng	隹	
雇员	gù yuán	隹	
雇主	gù zhǔ	隹	
瓜分	guā fēn	瓜	
瓜子	guā zǐ	瓜	
刮风	guā fēng	刂	
寡妇	guǎ fu	宀	
挂钩	guà gōu	扌	
挂号	guà hào	扌	
挂念	guà niàn	扌	
挂失	guà shī	扌	
乖	guāi	丿	
乖巧	guāi qiǎo	丿	
拐弯	guǎi wān	扌	
拐杖	guǎi zhàng	扌	
怪不得	guài bu de	忄	
怪物	guài wu	忄	
怪异	guài yì	忄	
关掉	guān diào	丷	
关节	guān jié	丷	
关税	guān shuì	丷	
关头	guān tóu	丷	
关照	guān zhào	丷	
观测	guān cè	见	
观感	guān gǎn	见	
观摩	guān mó	见	
观赏	guān shǎng	见	
观望	guān wàng	见	
官兵	guān bīng	宀	
官吏	guān lì	宀	
官僚	guān liáo	宀	
官僚主义	guān liáo zhǔ yì	宀	
官员	guān yuán	宀	
棺材	guān cai	木	
管家	guǎn jiā	⺮	
管教	guǎn jiào	⺮	
管理费	guǎn lǐ fèi	⺮	
管辖	guǎn xiá	⺮	
管用	guǎn yòng	⺮	
管子	Guǎn zǐ	⺮	
贯彻	guàn chè	贝	
贯穿	guàn chuān	贝	
贯通	guàn tōng	贝	
惯	guàn	忄	
惯例	guàn lì	忄	
惯性	guàn xìng	忄	
灌	guàn	氵	
灌溉	guàn gài	氵	
灌输	guàn shū	氵	
罐	guàn	缶	
罐头	guàn tou	缶	
光彩	guāng cǎi	儿	
光碟	guāng dié	儿	
光顾	guāng gù	儿	
光滑	guāng huá	儿	
光环	guāng huán	儿	
光缆	guāng lǎn	儿	
光芒	guāng máng	儿	
光明磊落	guāng míng lěi luò	儿	
光泽	Guāng zé	儿	
广义	guǎng yì	广	
归根到底	guī gēn dào dǐ	彐	
归还	guī huán	彐	
归结	guī jié	彐	
归来	guī lái	彐	
归纳	guī nà	彐	
归属	guī shǔ	彐	
归宿	guī sù	彐	
龟	guī	龟	
规格	guī gé	见	
规矩	guī ju	见	
闺女	guī ˙nu:	门	
瑰宝	guī bǎo	王	
轨迹	guǐ jì	车	
柜台	guì tái	木	
贵宾	guì bīn	贝	
贵重	guì zhòng	贝	
贵族	guì zú	贝	
桂花	guì huā	木	
滚动	gǔn dòng	氵	
棍	gùn	木	
棍子	gùn zi	木	
国宝	guó bǎo	囗	
国防	guó fáng	囗	
国画	guó huà	囗	
国徽	Guó huī	囗	
国情	guó qíng	囗	
国土	guó tǔ	囗	
国学	guó xué	囗	
国有	guó yǒu	囗	
果断	guǒ duàn	木	
果园	guǒ yuán	木	
果真	guǒ zhēn	木	
裹	guǒ	衣	
过半	guò bàn	辶	
过不去	guò bu qù	辶	
过错	guò cuò	辶	
过道	guò dào	辶	
过关	guò guān	辶	
过奖	guò jiǎng	辶	
过节	guò jié	辶	
过境	guò jìng	辶	
过滤	guò lǜ	辶	
过期	guò qī	辶	
过日子	guò rì zi	辶	
过剩	guò shèng	辶	
过失	guò shī	辶	
过头	guò tóu	辶	
过往	guò wǎng	辶	
过意不去	guò yì bù qù	辶	
过瘾	guò yǐn	辶	
过硬	guò yìng	辶	
过早	guò zǎo	辶	
咳嗽	ké sou	口	
还款	huán kuǎn	辶	
还原	huán yuán	辶	
海岸	hǎi àn	氵	
海拔	hǎi bá	氵	
海滨	hǎi bīn	氵	
海盗	hǎi dào	氵	
海量	hǎi liàng	氵	
海绵	hǎi mián	氵	
海面	hǎi miàn	氵	
海内外	hǎi nèi wài	氵	
海滩	hǎi tān	氵	
海峡	hǎi xiá	氵	
海啸	hǎi xiào	氵	
海域	hǎi yù	氵	
海运	hǎi yùn	氵	
海藻	hǎi zǎo	氵	
骇人听闻	hài rén tīng wén	马	
害虫	hài chóng	宀	
害臊	hài sào	宀	
害羞	hài xiū	宀	
酣畅	hān chàng	酉	
酣睡	hān shuì	酉	
含糊	hán hu	口	
含蓄	hán xù	口	
函授	hán shòu	凵	
涵盖	hán gài	氵	
涵义	hán yì	氵	
罕见	hǎn jiàn	⺳	
汗水	hàn shuǐ	氵	
旱	hàn	日	
旱灾	hàn zāi	日	
捍卫	hàn wèi	扌	
焊	hàn	火	
航海	háng hǎi	舟	
航天	háng tiān	舟	
航天员	háng tiān yuán	舟	
航行	háng xíng	舟	
航运	háng yùn	舟	
毫不	háo bù	毛	
毫不犹豫	háo bù yóu yù	毛	
毫无	háo wú	毛	
豪华	háo huá	豕	
好比	hǎo bǐ	女	
好歹	hǎo dǎi	女	
好感	hǎo gǎn	女	
好坏	hǎo huài	女	
好家伙	hǎo jiā huo	女	
好客	hào kè	女	
好评	hǎo píng	女	
好奇心	hào qí xīn	女	
好说	hǎo shuō	女	
好笑	hǎo xiào	女	
好心	hǎo xīn	女	
好心人	hǎo xīn rén	女	
好意	hǎo yì	女	
好在	hǎo zài	女	
号称	hào chēng	口	
浩劫	hào jié	氵	
耗	hào	耒	
耗费	hào fèi	耒	
耗时	hào shí	耒	
喝彩	hè cǎi	口	
禾苗	hé miáo	禾	
合唱	hé chàng	口	
合乎	hé hū	口	
合伙	hé huǒ	口	
合计	hé jì	口	
合情合理	hé qíng hé lǐ	口	
合影	hé yǐng	口	
合资	hé zī	口	
合作社	hé zuò shè	口	
何必	hé bì	亻	
何处	hé chù	亻	
何苦	hé kǔ	亻	
何况	hé kuàng	亻	
何时	hé shí	亻	
和蔼	hé ǎi	口	
和解	hé jiě	口	
和睦	hé mù	口	
和平共处	hé píng gòng chǔ	口	
和气	hé qi	口	
和尚	hé shang	口	
河流	hé liú	氵	
河畔	hé pàn	氵	
核	hé	木	
核电站	hé diàn zhàn	木	
核对	hé duì	木	
核能	hé néng	木	
核实	hé shí	木	
核桃	hé tao	木	
核武器	hé wǔ qì	木	
荷花	hé huā	艹	
贺电	hè diàn	贝	
贺信	hè xìn	贝	
赫然	hè rán	赤	
鹤立鸡群	hè lì jī qún	鸟	
黑白	hēi bái	黑	
黑客	hēi kè	黑	
黑马	hēi mǎ	黑	
黑手	hēi shǒu	黑	
黑心	hēi xīn	黑	
嘿	hēi	口	
痕迹	hén jì	疒	
恨不得	hèn bu de	忄	
哼	hēng	口	
横七竖八	héng qī shù bā	木	
横向	héng xiàng	木	
轰	hōng	车	
轰动	hōng dòng	车	
轰炸	hōng zhà	车	
哄	hōng	口	
哄堂大笑	hōng táng dà xiào	口	
烘干	hōng gān	火	
烘托	hōng tuō	火	
弘扬	hóng yáng	弓	
红灯	hóng dēng	纟	
红火	hóng huǒ	纟	
红扑扑	hóng pū pū	纟	
红润	hóng rùn	纟	
红薯	hóng shǔ	纟	
红眼	hóng yǎn	纟	
宏观	hóng guān	宀	
宏伟	hóng wěi	宀	
洪亮	hóng liàng	氵	
喉咙	hóu lóng	口	
吼	hǒu	口	
后备	hòu bèi	口	
后备箱	hòu bèi xiāng	口	
后代	hòu dài	口	
后盾	hòu dùn	口	
后顾之忧	hòu gù zhī yōu	口	
后期	hòu qī	口	
后勤	hòu qín	口	
后人	hòu rén	口	
后台	hòu tái	口	
后退	hòu tuì	口	
后续	hòu xù	口	
后遗症	hòu yí zhèng	口	
后裔	hòu yì	口	
后者	hòu zhě	口	
厚道	hòu dao	厂	
厚度	hòu dù	厂	
候选人	hòu xuǎn rén	亻	
呼风唤雨	hū fēng huàn yǔ	口	
呼唤	hū huàn	口	
呼救	hū jiù	口	
呼声	hū shēng	口	
呼吁	hū yù	口	
呼应	hū yìng	口	
忽高忽低	hū gāo hū dī	心	
忽悠	hū you	心	
胡闹	hú nào	⺼	
胡说	hú shuō	⺼	
胡思乱想	hú sī luàn xiǎng	⺼	
湖泊	hú pō	氵	
互补	hù bǔ	二	
互访	hù fǎng	二	
互信	hù xìn	二	
互助	Hù zhù	二	
护理	hù lǐ	扌	
糊	hú	米	
糊涂	hú tu	米	
花瓣	huā bàn	艹	
花卉	huā huì	艹	
花纹	huā wén	艹	
花样	huā yàng	艹	
哗变	huá biàn	口	
哗然	huá rán	口	
华丽	huá lì	十	
华侨	Huá qiáo	十	
华裔	Huá yì	十	
滑冰	huá bīng	氵	
滑稽	huá jī	氵	
滑梯	huá tī	氵	
滑雪	huá xuě	氵	
化肥	huà féi	匕	
化身	huà shēn	匕	
化纤	huà xiān	匕	
化险为夷	huà xiǎn wéi yí	匕	
化验	huà yàn	匕	
化妆	huà zhuāng	匕	
划时代	huà shí dài	刂	
划算	huá suàn	刂	
画册	huà cè	田	
画龙点睛	huà lóng diǎn jīng	田	
画蛇添足	huà shé tiān zú	田	
画展	huà zhǎn	田	
话费	huà fèi	讠	
话筒	huà tǒng	讠	
话语	huà yǔ	讠	
怀抱	huái bào	忄	
怀旧	huái jiù	忄	
怀里	huái lǐ	忄	
怀孕	huái yùn	忄	
怀着	huáizhe	忄	
槐树	huái shù	木	
坏事	huài shì	土	
环球	huán qiú	王	
环绕	huán rào	王	
缓	huǎn	纟	
缓和	huǎn hé	纟	
缓缓	huǎn huǎn	纟	
缓慢	huǎn màn	纟	
幻觉	huàn jué	幺	
幻影	huàn yǐng	幺	
唤起	huàn qǐ	口	
换成	huàn chéng	扌	
换取	huàn qǔ	扌	
换位	huàn wèi	扌	
换言之	huàn yán zhī	扌	
患	huàn	心	
患病	huàn bìng	心	
患有	huàn yǒu	心	
焕发	huàn fā	火	
欢呼	huān hū	欠	
欢聚	huān jù	欠	
欢快	huān kuài	欠	
欢声笑语	huān shēng xiào yǔ	欠	
荒	huāng	艹	
荒诞	huāng dàn	艹	
荒凉	huāng liáng	艹	
荒谬	huāng miù	艹	
慌乱	huāng luàn	忄	
慌张	huāng zhāng	忄	
皇宫	huáng gōng	白	
皇后	huáng hòu	白	
皇上	huáng shang	白	
皇室	huáng shì	白	
黄昏	huáng hūn	黄	
恍然大悟	huǎng rán dà wù	忄	
谎话	huǎng huà	讠	
谎言	huǎng yán	讠	
晃	huǎng	日	
晃荡	huàng dang	日	
灰	huī	火	
灰尘	huī chén	火	
灰心	huī xīn	火	
挥	huī	扌	
辉煌	huī huáng	⺌	
回归	huí guī	囗	
回扣	huí kòu	囗	
回馈	huí kuì	囗	
回落	huí luò	囗	
回升	huí shēng	囗	
回首	huí shǒu	囗	
回味	huí wèi	囗	
回想	huí xiǎng	囗	
回忆录	huí yì lù	囗	
悔恨	huǐ hèn	忄	
毁坏	huǐ huài	殳	
毁灭	huǐ miè	殳	
汇合	huì hé	氵	
汇集	huì jí	氵	
汇聚	huì jù	氵	
会场	huì chǎng	人	
会面	huì miàn	人	
会晤	huì wù	人	
会意	huì yì	人	
会诊	huì zhěn	人	
绘声绘色	huì shēng huì sè	纟	
贿赂	huì lù	贝	
昏迷	hūn mí	日	
婚纱	hūn shā	女	
婚姻	hūn yīn	女	
浑身	hún shēn	氵	
魂	hún	鬼	
混凝土	hùn níng tǔ	氵	
混淆	hùn xiáo	氵	
混浊	hùn zhuó	氵	
豁	huá	谷	
豁出去	huō chu qu	谷	
豁达	huò dá	谷	
活儿	huó r	氵	
活该	huó gāi	氵	
活期	huó qī	氵	
火暴	huǒ bào	火	
火锅	huǒ guō	火	
火候	huǒ hou	火	
火花	huǒ huā	火	
火炬	huǒ jù	火	
火辣辣	huǒ là là	火	
火热	huǒ rè	火	
火山	huǒ shān	火	
火速	huǒ sù	火	
火焰	huǒ yàn	火	
火药	huǒ yào	火	
伙食	huǒ shí	亻	
或多或少	huò duō huò shǎo	戈	
货币	huò bì	贝	
货车	huò chē	贝	
货物	huò wù	贝	
货运	huò yùn	贝	
获胜	huò shèng	艹	
获悉	huò xī	艹	
祸害	huò hài	礻	
霍乱	huò luàn	雨	
讥笑	jī xiào	讠	
饥饿	jī è	饣	
机舱	jī cāng	木	
机动	jī dòng	木	
机灵	jī ling	木	
机密	jī mì	木	
机智	jī zhì	木	
肌肤	jī fū	⺼	
迹象	jì xiàng	辶	
积	jī	禾	
积淀	jī diàn	禾	
积蓄	jī xù	禾	
基本功	jī běn gōng	土	
基层	jī céng	土	
基因	jī yīn	土	
基于	jī yú	土	
基准	jī zhǔn	土	
畸形	jī xíng	田	
激发	jī fā	氵	
激光	jī guāng	氵	
激化	jī huà	氵	
激活	jī huó	氵	
激励	jī lì	氵	
激起	jī qǐ	氵	
激素	jī sù	氵	
及	jí	又	
及其	jí qí	又	
及早	jí zǎo	又	
吉普	Jí pǔ	口	
吉他	jí tā	口	
吉祥物	jí xiáng wù	口	
级别	jí bié	纟	
即	jí	卩	
即便	jí biàn	卩	
即可	jí kě	卩	
极度	jí dù	木	
极力	jí lì	木	
极少数	jí shǎo shù	木	
极为	jí wéi	木	
极限	jí xiàn	木	
急剧	jí jù	心	
急迫	jí pò	心	
急性	jí xìng	心	
急需	jí xū	心	
急于	jí yú	心	
急诊	jí zhěn	心	
急转弯	jí zhuǎn wān	心	
脊梁	jǐ liáng	⺼	
棘手	jí shǒu	木	
集会	jí huì	隹	
集结	jí jié	隹	
集邮	jí yóu	隹	
集装箱	jí zhuāng xiāng	隹	
集资	jí zī	隹	
嫉妒	jí dù	女	
几率	jī lǜ	几	
挤压	jǐ yā	扌	
计	Jì	讠	
计策	jì cè	讠	
计较	jì jiào	讠	
计时	jì shí	讠	
记号	jì hao	讠	
记忆犹新	jì yì yóu xīn	讠	
纪录片	jì lù piàn	纟	
纪念碑	jì niàn bēi	纟	
纪念馆	jì niàn guǎn	纟	
纪念日	jì niàn rì	纟	
纪实	jì shí	纟	
忌	jì	心	
忌讳	jì huì	心	
忌口	jì kǒu	心	
技艺	jì yì	扌	
剂	jì	刂	
继	jì	纟	
继而	jì ér	纟	
继父	jì fù	纟	
继母	jì mǔ	纟	
寂静	jì jìng	宀	
寂寞	jì mò	宀	
寄托	jì tuō	宀	
祭	Zhài	示	
祭奠	jì diàn	示	
祭祀	jì sì	示	
加紧	jiā jǐn	力	
加剧	jiā jù	力	
加深	jiā shēn	力	
加重	jiā zhòng	力	
佳节	jiā jié	亻	
家伙	jiā huo	宀	
家家户户	jiā jiā hù hù	宀	
家教	jiā jiào	宀	
家境	jiā jìng	宀	
家禽	jiā qín	宀	
家用	jiā yòng	宀	
家喻户晓	jiā yù hù xiǎo	宀	
家政	jiā zhèng	宀	
家族	jiā zú	宀	
嘉年华	jiā nián huá	口	
假定	jiǎ dìng	亻	
假冒	jiǎ mào	亻	
假设	jiǎ shè	亻	
假使	jiǎ shǐ	亻	
假装	jiǎ zhuāng	亻	
价位	jià wèi	亻	
价值观	jià zhí guān	亻	
驾	Jià	马	
驾车	jià chē	马	
驾驭	jià yù	马	
架势	jià shi	木	
架子	jià zi	木	
嫁	jià	女	
嫁妆	jià zhuang	女	
奸诈	jiān zhà	女	
尖端	jiān duān	小	
尖锐	jiān ruì	小	
坚持不懈	jiān chí bù xiè	土	
坚韧	jiān rèn	土	
坚实	jiān shí	土	
坚守	jiān shǒu	土	
坚信	jiān xìn	土	
坚硬	jiān yìng	土	
歼灭	jiān miè	歹	
间谍	jiàn dié	门	
间断	jiàn duàn	门	
间隔	jiàn gé	门	
间隙	jiàn xì	门	
肩膀	jiān bǎng	⺼	
肩负	jiān fù	⺼	
艰巨	jiān jù	又	
艰苦奋斗	jiān kǔ fèn dòu	又	
艰险	jiān xiǎn	又	
艰辛	jiān xīn	又	
兼	jiān	丷	
兼顾	jiān gù	丷	
兼任	jiān rèn	丷	
兼容	jiān róng	丷	
兼职	jiān zhí	丷	
监察	jiān chá	皿	
监管	jiān guǎn	皿	
监护	jiān hù	皿	
监控	jiān kòng	皿	
监视	jiān shì	皿	
监狱	jiān yù	皿	
煎	jiān	灬	
拣	jiǎn	扌	
减免	jiǎn miǎn	冫	
减弱	jiǎn ruò	冫	
减速	jiǎn sù	冫	
减压	jiǎn yā	冫	
检察	jiǎn chá	木	
检讨	jiǎn tǎo	木	
简称	jiǎn chēng	⺮	
简短	jiǎn duǎn	⺮	
简化	jiǎn huà	⺮	
简洁	jiǎn jié	⺮	
简陋	jiǎn lòu	⺮	
简体字	jiǎn tǐ zì	⺮	
简要	jiǎn yào	⺮	
简易	jiǎn yì	⺮	
见解	jiàn jiě	见	
见钱眼开	jiàn qián yǎn kāi	见	
见仁见智	jiàn rén jiàn zhì	见	
见识	jiàn shi	见	
见外	jiàn wài	见	
见效	jiàn xiào	见	
见义勇为	jiàn yì yǒng wéi	见	
见证	jiàn zhèng	见	
建交	jiàn jiāo	廴	
建树	jiàn shù	廴	
建筑师	jiàn zhù shī	廴	
建筑物	jiàn zhù wù	廴	
贱	jiàn	贝	
健美	jiàn měi	亻	
健壮	jiàn zhuàng	亻	
溅	jiàn	氵	
鉴别	jiàn bié	金	
鉴赏	jiàn shǎng	金	
鉴于	jiàn yú	金	
姜	Jiāng	女	
僵	jiāng	亻	
僵化	jiāng huà	亻	
僵局	jiāng jú	亻	
讲解	jiǎng jiě	讠	
讲述	jiǎng shù	讠	
讲学	jiǎng xué	讠	
奖杯	jiǎng bēi	大	
奖牌	jiǎng pái	大	
奖品	jiǎng pǐn	大	
奖项	jiǎng xiàng	大	
降临	jiàng lín	阝	
交叉	jiāo chā	亠	
交锋	jiāo fēng	亠	
交付	jiāo fù	亠	
交集	jiāo jí	亠	
交接	jiāo jiē	亠	
交界	jiāo jiè	亠	
交纳	jiāo nà	亠	
交情	jiāo qing	亠	
交涉	jiāo shè	亠	
交谈	jiāo tán	亠	
交替	jiāo tì	亠	
交头接耳	jiāo tóu jiē ěr	亠	
交响乐	jiāo xiǎng yuè	亠	
郊外	jiāo wài	阝	
郊游	jiāo yóu	阝	
娇惯	jiāo guàn	女	
娇气	jiāo qì	女	
浇	jiāo	氵	
胶囊	jiāo náng	⺼	
胶片	jiāo piàn	⺼	
焦	Jiāo	灬	
焦急	jiāo jí	灬	
焦距	jiāo jù	灬	
焦虑	jiāo lǜ	灬	
焦躁	jiāo zào	灬	
礁石	jiāo shí	石	
角落	jiǎo luò	角	
角逐	jué zhú	角	
狡猾	jiǎo huá	犭	
绞	jiǎo	纟	
矫正	jiǎo zhèng	矢	
搅	jiǎo	扌	
搅拌	jiǎo bàn	扌	
缴	jiǎo	纟	
缴费	jiǎo fèi	纟	
缴纳	jiǎo nà	纟	
叫板	jiào bǎn	口	
叫好	jiào hǎo	口	
轿车	jiào chē	车	
较劲	jiào jìn	车	
较量	jiào liàng	车	
教科书	jiào kē shū	攵	
教条	jiào tiáo	攵	
教养	jiào yǎng	攵	
阶层	jiē céng	阝	
阶级	jiē jí	阝	
阶梯	jiē tī	阝	
皆	jiē	白	
接班	jiē bān	扌	
接班人	jiē bān rén	扌	
接二连三	jiē èr lián sān	扌	
接轨	jiē guǐ	扌	
接济	jiē jì	扌	
接见	jiē jiàn	扌	
接力	jiē lì	扌	
接纳	jiē nà	扌	
接手	jiē shǒu	扌	
接送	jiē sòng	扌	
接替	jiē tì	扌	
接听	jiē tīng	扌	
接通	jiē tōng	扌	
揭发	jiē fā	扌	
揭露	jiē lù	扌	
揭示	jiē shì	扌	
揭晓	jiē xiǎo	扌	
节俭	jié jiǎn	艹	
节气	jié qi	艹	
节水	jié shuǐ	艹	
节衣缩食	jié yī suō shí	艹	
劫	jié	力	
劫持	jié chí	力	
洁净	jié jìng	氵	
结冰	jié bīng	纟	
结晶	jié jīng	纟	
结局	jié jú	纟	
结识	jié shí	纟	
结尾	jié wěi	纟	
截	jié	戈	
截然不同	jié rán bù tóng	戈	
竭尽全力	jié jìn quán lì	立	
竭力	jié lì	立	
解答	jiě dá	角	
解读	jiě dú	角	
解雇	jiě gù	角	
解救	jiě jiù	角	
解剖	jiě pōu	角	
解散	jiě sàn	角	
解体	jiě tǐ	角	
解脱	jiě tuō	角	
解围	jiě wéi	角	
解析	jiě xī	角	
介入	jiè rù	人	
介意	jiè yì	人	
介于	jiè yú	人	
戒备	jiè bèi	戈	
戒烟	jiè yān	戈	
戒指	jiè zhi	戈	
届时	jiè shí	尸	
界定	jiè dìng	田	
界线	jiè xiàn	田	
界限	jiè xiàn	田	
借口	jiè kǒu	亻	
借条	jiè tiáo	亻	
借用	jiè yòng	亻	
借助	jiè zhù	亻	
金属	jīn shǔ	金	
金字塔	jīn zì tǎ	金	
金子	Jīn zǐ	金	
津津有味	jīn jīn yǒu wèi	氵	
津贴	jīn tiē	氵	
筋	jīn	⺮	
仅次于	jǐn cì yú	亻	
尽情	jìn qíng	尸	
尽头	jìn tóu	尸	
尽早	jǐn zǎo	尸	
紧凑	jǐn còu	糸	
紧接着	jǐn jiē zhe	糸	
紧迫	jǐn pò	糸	
紧缺	jǐn quē	糸	
紧缩	jǐn suō	糸	
谨慎	jǐn shèn	讠	
锦旗	jǐn qí	钅	
劲头	jìn tóu	力	
近年来	jìn nián lái	辶	
进场	jìn chǎng	辶	
进程	jìn chéng	辶	
进出	jìn chū	辶	
进出口	jìn chū kǒu	辶	
进度	jìn dù	辶	
进而	jìn ér	辶	
进修	jìn xiū	辶	
晋升	jìn shēng	日	
浸泡	jìn pào	氵	
禁不住	jīn bu zhù	示	
禁忌	jìn jì	示	
禁区	jìn qū	示	
经	Jīng	纟	
经度	jīng dù	纟	
经久不息	jīng jiǔ bù xī	纟	
经贸	jīng mào	纟	
经商	jīng shāng	纟	
经受	jīng shòu	纟	
茎	jīng	艹	
荆棘	jīng jí	刂	
惊	jīng	忄	
惊诧	jīng chà	忄	
惊慌	jīng huāng	忄	
惊慌失措	jīng huāng shī cuò	忄	
惊奇	jīng qí	忄	
惊叹	jīng tàn	忄	
惊天动地	jīng tiān dòng dì	忄	
惊险	jīng xiǎn	忄	
惊心动魄	jīng xīn dòng pò	忄	
惊醒	jīng xǐng	忄	
惊讶	jīng yà	忄	
晶莹	jīng yíng	日	
兢兢业业	jīng jīng yè yè	儿	
精打细算	jīng dǎ xì suàn	米	
精华	jīng huá	米	
精简	jīng jiǎn	米	
精练	jīng liàn	米	
精妙	jīng miào	米	
精明	jīng míng	米	
精疲力竭	jīng pí lì jié	米	
精确	jīng què	米	
精神病	jīng shén bìng	米	
精髓	jīng suǐ	米	
精通	jīng tōng	米	
精细	jīng xì	米	
精心	jīng xīn	米	
精益求精	jīng yì qiú jīng	米	
精英	jīng yīng	米	
精致	jīng zhì	米	
颈部	jǐng bù	页	
景观	jǐng guān	日	
景区	jǐng qū	日	
警车	jǐng chē	言	
警官	jǐng guān	言	
警惕	jǐng tì	言	
警钟	jǐng zhōng	言	
净化	jìng huà	冫	
竞技	jìng jì	立	
竞相	jìng xiāng	立	
竞选	jìng xuǎn	立	
竟	jìng	立	
竟敢	jìng gǎn	立	
敬	jìng	攵	
敬爱	jìng ài	攵	
敬而远之	jìng ér yuǎn zhī	攵	
敬酒	jìng jiǔ	攵	
敬礼	jìng lǐ	攵	
敬佩	jìng pèi	攵	
敬请	jìng qǐng	攵	
敬业	jìng yè	攵	
敬意	jìng yì	攵	
敬重	jìng zhòng	攵	
境地	jìng dì	土	
境界	jìng jiè	土	
境内	jìng nèi	土	
境外	jìng wài	土	
境遇	jìng yù	土	
静止	jìng zhǐ	青	
窘迫	jiǒng pò	穴	
纠缠	jiū chán	纟	
揪	jiū	扌	
久违	jiǔ wéi	丿	
久仰	jiǔ yǎng	丿	
酒精	jiǔ jīng	酉	
酒楼	jiǔ lóu	酉	
救护车	jiù hù chē	攵	
救济	jiù jì	攵	
救治	jiù zhì	攵	
就餐	jiù cān	尢	
就地	jiù dì	尢	
就读	jiù dú	尢	
就近	jiù jìn	尢	
就任	jiù rèn	尢	
就医	jiù yī	尢	
就诊	jiù zhěn	尢	
就职	jiù zhí	尢	
就座	jiù zuò	尢	
舅舅	jiù jiu	臼	
居高临下	jū gāo lín xià	户	
居民楼	jū mín lóu	户	
拘留	jū liú	扌	
拘束	jū shù	扌	
鞠躬	jū gōng	革	
局部	jú bù	尸	
局势	jú shì	尸	
局限	jú xiàn	尸	
菊花	jú huā	艹	
橘子	jú zi	木	
沮丧	jǔ sàng	氵	
举报	jǔ bào	丶	
举措	jǔ cuò	丶	
举例	jǔ lì	丶	
举世闻名	jǔ shì wén míng	丶	
举世无双	jǔ shì wú shuāng	丶	
举世瞩目	jǔ shì zhǔ mù	丶	
举一反三	jǔ yī fǎn sān	丶	
举止	jǔ zhǐ	丶	
举重	jǔ zhòng	丶	
巨额	jù é	匚	
巨人	jù rén	匚	
巨头	jù tóu	匚	
巨星	jù xīng	匚	
巨型	jù xíng	匚	
剧烈	jù liè	刂	
剧目	jù mù	刂	
剧情	jù qíng	刂	
剧团	jù tuán	刂	
剧院	jù yuàn	刂	
剧组	jù zǔ	刂	
据此	jù cǐ	扌	
据悉	jù xī	扌	
距	jù	足	
锯	jū	钅	
聚集	jù jí	耳	
聚精会神	jù jīng huì shén	耳	
捐献	juān xiàn	扌	
卷入	juǎn rù	㔾	
卷子	juǎn zi	㔾	
决议	jué yì	冫	
诀别	jué bié	讠	
诀窍	jué qiào	讠	
绝技	jué jì	纟	
绝缘	jué yuán	纟	
绝招	jué zhāo	纟	
觉醒	jué xǐng	见	
倔	jué	亻	
倔强	jué jiàng	亻	
崛起	jué qǐ	山	
爵士	jué shì	爫	
嚼	jiáo	口	
军官	jūn guān	车	
君子	jūn zǐ	口	
均衡	jūn héng	土	
均匀	jūn yún	土	
俊	jùn	亻	
俊俏	jùn qiào	亻	
骏马	jùn mǎ	马	
竣工	jùn gōng	立	
卡车	kǎ chē	卜	
卡片	kǎ piàn	卜	
卡通	kǎ tōng	卜	
卡子	qiǎ zi	卜	
开办	kāi bàn	廾	
开采	kāi cǎi	廾	
开场	kāi chǎng	廾	
开场白	kāi chǎng bái	廾	
开除	kāi chú	廾	
开动	kāi dòng	廾	
开发区	kāi fā qū	廾	
开发商	kāi fā shāng	廾	
开工	kāi gōng	廾	
开垦	kāi kěn	廾	
开口	kāi kǒu	廾	
开阔	kāi kuò	廾	
开朗	kāi lǎng	廾	
开辟	kāi pì	廾	
开启	kāi qǐ	廾	
开枪	kāi qiāng	廾	
开拓	kāi tuò	廾	
开天辟地	kāi tiān pì dì	廾	
开销	kāi xiāo	廾	
开张	kāi zhāng	廾	
开支	kāi zhī	廾	
凯歌	kǎi gē	几	
楷模	kǎi mó	木	
刊登	kān dēng	刂	
刊物	kān wù	刂	
勘探	kān tàn	力	
堪称	kān chēng	土	
侃大山	kǎn dà shān	亻	
砍	kǎn	石	
看得出	kàn de chū	目	
看护	kān hù	目	
看热闹	kàn rè nao	目	
看似	kàn sì	目	
看台	kàn tái	目	
看样子	kàn yàng zi	目	
看中	kàn zhòng	目	
看重	kàn zhòng	目	
慷慨	kāng kǎi	忄	
扛	gāng	扌	
抗衡	kàng héng	扌	
抗拒	kàng jù	扌	
抗生素	kàng shēng sù	扌	
抗争	kàng zhēng	扌	
考量	kǎo liáng	耂	
烤	kǎo	火	
靠拢	kào lǒng	非	
苛刻	kē kè	艹	
科幻	kē huàn	禾	
科目	kē mù	禾	
科普	kē pǔ	禾	
磕	kē	石	
壳	qiào	士	
可悲	kě bēi	口	
可不是	kě bu shì	口	
可乘之机	kě chéng zhī jī	口	
可耻	kě chǐ	口	
可恶	kě wù	口	
可歌可泣	kě gē kě qì	口	
可观	kě guān	口	
可贵	kě guì	口	
可口	kě kǒu	口	
可谓	kě wèi	口	
可想而知	kě xiǎng ér zhī	口	
可笑	kě xiào	口	
可信	kě xìn	口	
可行	kě xíng	口	
可疑	kě yí	口	
克隆	kè lóng	儿	
克制	kè zhì	儿	
刻苦	kè kǔ	刂	
刻意	kè yì	刂	
刻舟求剑	kè zhōu qiú jiàn	刂	
客房	kè fáng	宀	
客机	kè jī	宀	
客流	kè liú	宀	
客运	kè yùn	宀	
恳求	kěn qiú	心	
啃	kěn	口	
坑	kēng	土	
空白	kòng bái	穴	
空荡荡	kōng dàng dàng	穴	
空地	kōng dì	穴	
空难	kōng nàn	穴	
空前	kōng qián	穴	
空隙	kòng xì	穴	
空想	kōng xiǎng	穴	
空虚	kōng xū	穴	
恐怖	kǒng bù	心	
恐慌	kǒng huāng	心	
恐惧	kǒng jù	心	
恐龙	kǒng lóng	心	
恐吓	kǒng hè	心	
控告	kòng gào	扌	
抠	kōu	扌	
口碑	kǒu bēi	口	
口才	kǒu cái	口	
口吃	kǒu chī	口	
口感	kǒu gǎn	口	
口径	kǒu jìng	口	
口令	kǒu lìng	口	
口气	kǒu qì	口	
口腔	kǒu qiāng	口	
口哨	kǒu shào	口	
口水	kǒu shuǐ	口	
口头	kǒu tóu	口	
口味	kǒu wèi	口	
口香糖	kǒu xiāng táng	口	
口音	kǒu yīn	口	
口罩	kǒu zhào	口	
口子	kǒu zi	口	
扣除	kòu chú	扌	
扣留	kòu liú	扌	
扣人心弦	kòu rén xīn xián	扌	
扣押	kòu yā	扌	
枯燥	kū zào	木	
哭泣	kū qì	口	
哭笑不得	kū xiào bù dé	口	
窟窿	kū long	穴	
苦力	kǔ lì	艹	
苦练	kǔ liàn	艹	
苦难	kǔ nàn	艹	
苦恼	kǔ nǎo	艹	
苦笑	kǔ xiào	艹	
苦心	kǔ xīn	艹	
酷似	kù sì	酉	
夸	kuā	大	
夸大	kuā dà	大	
夸奖	kuā jiǎng	大	
夸夸其谈	kuā kuā qí tán	大	
夸耀	kuā yào	大	
夸张	kuā zhāng	大	
垮	kuǎ	土	
挎	kuà	扌	
跨国	kuà guó	足	
跨越	kuà yuè	足	
快捷	kuài jié	忄	
宽敞	kuān chang	宀	
宽泛	kuān fàn	宀	
宽厚	kuān hòu	宀	
宽容	kuān róng	宀	
宽恕	kuān shù	宀	
宽松	kuān sōng	宀	
款式	kuǎn shì	欠	
款项	kuǎn xiàng	欠	
框	kuàng	木	
框架	kuàng jià	木	
筐	kuāng	⺮	
狂欢	kuáng huān	犭	
狂欢节	kuáng huān jié	犭	
狂热	kuáng rè	犭	
况且	kuàng qiě	冫	
旷课	kuàng kè	日	
矿藏	kuàng cáng	石	
亏本	kuī běn	二	
亏损	kuī sǔn	二	
昆虫	kūn chóng	日	
捆	kǔn	扌	
困惑	kùn huò	囗	
困境	kùn jìng	囗	
扩	kuò	扌	
扩建	kuò jiàn	扌	
扩散	kuò sàn	扌	
扩张	kuò zhāng	扌	
括弧	kuò hú	扌	
阔绰	kuò chuò	门	
拉动	lā dòng	扌	
拉拢	lā lǒng	扌	
拉锁	lā suǒ	扌	
喇叭	lǎ ba	口	
腊月	Là yuè	⺼	
蜡	là	虫	
蜡烛	là zhú	虫	
辣椒	là jiāo	辛	
啦啦队	lā lā duì	口	
来宾	Lái bīn	木	
来电	lái diàn	木	
来访	lái fǎng	木	
来回	lái huí	木	
来历	lái lì	木	
来临	lái lín	木	
来龙去脉	lái lóng qù mài	木	
来年	lái nián	木	
来源于	lái yuán yú	木	
拦	lán	扌	
栏	lán	木	
栏杆	lán gān	木	
蓝图	lán tú	艹	
揽	lǎn	扌	
缆车	lǎn chē	纟	
懒得	lǎn dé	忄	
懒惰	lǎn duò	忄	
滥用	làn yòng	氵	
狼	láng	犭	
狼狈	láng bèi	犭	
朗诵	lǎng sòng	月	
浪	làng	氵	
捞	lāo	扌	
劳动力	láo dòng lì	力	
劳累	láo lèi	力	
劳务	láo wù	力	
牢固	láo gù	牛	
牢记	láo jì	牛	
牢牢	láo láo	牛	
唠叨	láo dao	口	
老伴儿	lǎo bàn r	老	
老大	lǎo dà	老	
老汉	lǎo hàn	老	
老化	lǎo huà	老	
老人家	lǎo rén jiā	老	
老实说	lǎo shí shuō	老	
老远	lǎo yuǎn	老	
老字号	lǎo zì hào	老	
姥姥	lǎo lao	女	
姥爷	lǎo ye	女	
潦草	liáo cǎo	氵	
涝	lào	氵	
乐器	yuè qì	丿	
乐意	lè yì	丿	
乐园	lè yuán	丿	
了结	liǎo jié	亅	
了却	liǎo què	亅	
勒	lè	力	
雷同	léi tóng	雨	
类别	lèi bié	大	
累积	lěi jī	糸	
累计	lěi jì	糸	
棱角	léng jiǎo	木	
冷淡	lěng dàn	冫	
冷冻	lěng dòng	冫	
冷酷	lěng kù	冫	
冷酷无情	lěng kù wú qíng	冫	
冷落	lěng luò	冫	
冷门	lěng mén	冫	
冷漠	lěng mò	冫	
冷笑	lěng xiào	冫	
冷战	Lěng zhàn	冫	
愣	lèng	忄	
离谱儿	lí pǔr5	禸	
离奇	lí qí	禸	
离职	lí zhí	禸	
黎明	lí míng	黍	
礼服	lǐ fú	礻	
礼品	lǐ pǐn	礻	
礼仪	lǐ yí	礻	
里程碑	lǐ chéng bēi	里	
理睬	lǐ cǎi	王	
理会	lǐ huì	王	
理科	lǐ kē	王	
理念	lǐ niàn	王	
理事	lǐ shì	王	
理所当然	lǐ suǒ dāng rán	王	
理性	lǐ xìng	王	
理直气壮	lǐ zhí qì zhuàng	王	
力不从心	lì bù cóng xīn	力	
力度	lì dù	力	
力求	lì qiú	力	
力所能及	lì suǒ néng jí	力	
力争	lì zhēng	力	
历程	lì chéng	厂	
历届	lì jiè	厂	
历经	lì jīng	厂	
历来	lì lái	厂	
历时	lì shí	厂	
立方	lì fāng	立	
立方米	lì fāng mǐ	立	
立功	lì gōng	立	
立交桥	lì jiāo qiáo	立	
立体	lì tǐ	立	
立足	lì zú	立	
利害	lì hài	刂	
利率	lì lǜ	刂	
利索	lì suo	刂	
励志	lì zhì	力	
粒	lì	米	
连滚带爬	lián gǔn dài pá	辶	
连绵	lián mián	辶	
连任	lián rèn	辶	
连锁	lián suǒ	辶	
连锁店	lián suǒ diàn	辶	
连夜	lián yè	辶	
帘子	lián zi	巾	
怜惜	lián xī	忄	
莲子	lián zǐ	艹	
联邦	lián bāng	耳	
联欢	lián huān	耳	
联网	lián wǎng	耳	
廉价	lián jià	广	
廉洁	lián jié	广	
廉正	lián zhèng	广	
廉政	lián zhèng	广	
脸颊	liǎn jiá	⺼	
炼	liàn	火	
恋恋不舍	liàn liàn bù shě	心	
良	liáng	艮	
良心	liáng xīn	艮	
良性	liáng xìng	艮	
凉爽	liáng shuǎng	冫	
两口子	liǎng kǒu zi	一	
两栖	liǎng qī	一	
亮点	liàng diǎn	亠	
亮丽	liàng lì	亠	
亮相	liàng xiàng	亠	
谅解	liàng jiě	讠	
辽阔	liáo kuò	辶	
疗法	liáo fǎ	疒	
疗效	liáo xiào	疒	
寥寥无几	liáo liáo wú jǐ	宀	
料到	liào dào	斗	
料理	liào lǐ	斗	
列举	liè jǔ	刂	
劣势	liè shì	力	
劣质	liè zhì	力	
烈士	liè shì	灬	
猎犬	liè quǎn	犭	
猎人	liè rén	犭	
裂缝	liè fèng	衣	
裂痕	liè hén	衣	
咧嘴	liě zuǐ	口	
拎	līn	扌	
邻国	lín guó	阝	
临	lín	丨	
临床	lín chuáng	丨	
临街	lín jiē	丨	
临近	lín jìn	丨	
淋	lín	氵	
灵	líng	彐	
灵感	líng gǎn	彐	
灵魂	líng hún	彐	
灵机一动	líng jī yī dòng	彐	
灵敏	líng mǐn	彐	
灵巧	líng qiǎo	彐	
灵通	líng tōng	彐	
凌晨	líng chén	冫	
零花钱	líng huā qián	雨	
零件	líng jiàn	雨	
零钱	líng qián	雨	
零售	líng shòu	雨	
领队	lǐng duì	页	
领略	lǐng lu:è	页	
领会	lǐng huì	页	
领军	lǐng jūn	页	
领事	lǐng shì	页	
领事馆	lǐng shì guǎn	页	
领土	lǐng tǔ	页	
领悟	lǐng wù	页	
领养	lǐng yǎng	页	
领域	lǐng yù	页	
溜	liū	氵	
溜达	liū da	氵	
浏览	liú lǎn	氵	
浏览器	liú lǎn qì	氵	
流畅	liú chàng	氵	
流程	liú chéng	氵	
流浪	liú làng	氵	
流泪	liú lèi	氵	
流量	liú liàng	氵	
流露	liú lù	氵	
流氓	liú máng	氵	
流入	liú rù	氵	
流失	liú shī	氵	
流水	liú shuǐ	氵	
流淌	liú tǎng	氵	
流向	liú xiàng	氵	
流血	liú xuè	氵	
流域	liú yù	氵	
流转	liú zhuǎn	氵	
留恋	liú liàn	田	
留念	liú niàn	田	
留神	liú shén	田	
留心	liú xīn	田	
留意	liú yì	田	
遛	liù	辶	
柳树	liǔ shù	木	
龙舟	lóng zhōu	龙	
笼统	lǒng tǒng	⺮	
笼罩	lǒng zhào	⺮	
笼子	lóng zi	⺮	
聋	lóng	耳	
聋人	lóng rén	耳	
隆重	lóng zhòng	阝	
垄断	lǒng duàn	龙	
搂	lōu	扌	
芦花	lú huā	艹	
炉灶	lú zào	火	
炉子	lú zi	火	
卤味	lǔ wèi	卤	
鲁莽	lǔ mǎng	鱼	
录制	lù zhì	彐	
鹿	lù	鹿	
路程	lù chéng	足	
路灯	lù dēng	足	
路段	lù duàn	足	
路况	lù kuàng	足	
路面	lù miàn	足	
路人	lù rén	足	
路途	lù tú	足	
路子	lù zi	足	
露面	lòu miàn	雨	
露天	lù tiān	雨	
旅程	lǚ chéng	方	
旅途	lǚ tú	方	
铝	lǚ	钅	
屡	lǚ	尸	
屡次	lǚ cì	尸	
缕	lǚ	纟	
履行	lǚ xíng	尸	
率	lǜ	玄	
绿地	lǜ dì	纟	
绿灯	lǜ dēng	纟	
孪生	luán shēng	子	
卵	luǎn	卩	
乱七八糟	luàn qī bā zāo	乚	
抡	lūn	扌	
伦理	lún lǐ	亻	
轮换	lún huàn	车	
轮廓	lún kuò	车	
轮流	lún liú	车	
轮胎	lún tāi	车	
论述	lùn shù	讠	
论坛	lùn tán	讠	
论证	lùn zhèng	讠	
罗	Luó	罒	
萝卜	luó bo	艹	
螺丝	luó sī	虫	
裸	luǒ	衤	
裸露	luǒ lù	衤	
络绎不绝	luò yì bù jué	纟	
落差	luò chā	艹	
落地	luò dì	艹	
落户	luò hù	艹	
落下	luò xià	艹	
麻	Má	麻	
麻痹	má bì	麻	
麻将	má jiàng	麻	
麻辣	má là	麻	
麻木	má mù	麻	
麻醉	má zuì	麻	
马后炮	mǎ hòu pào	马	
马虎	mǎ hu	马	
马力	mǎ lì	马	
马桶	mǎ tǒng	马	
马戏	mǎ xì	马	
码	mǎ	石	
埋藏	mái cáng	土	
埋伏	mái fú	土	
埋没	mái mò	土	
埋怨	mán yuàn	土	
买不起	mǎi bu qǐ	大	
迈	mài	辶	
迈进	mài jìn	辶	
卖弄	mài nong	十	
脉搏	mài bó	⺼	
脉络	mài luò	⺼	
蛮	mán	虫	
瞒	mán	目	
满怀	mǎn huái	氵	
慢慢来	màn màn lái	忄	
慢性	màn xìng	忄	
漫	màn	氵	
漫游	màn yóu	氵	
蔓延	màn yán	艹	
忙活	máng huo	忄	
忙碌	máng lù	忄	
忙乱	máng luàn	忄	
盲目	máng mù	目	
茫然	máng rán	艹	
矛头	máo tóu	矛	
茅台	Máo tái	艹	
茅台酒	máo tái jiǔ	艹	
茂密	mào mì	艹	
茂盛	mào shèng	艹	
冒充	mào chōng	冂	
冒犯	mào fàn	冂	
冒昧	mào mèi	冂	
冒险	mào xiǎn	冂	
没劲	méi jìn	氵	
没落	mò luò	氵	
没说的	méi shuō de	氵	
没完没了	méi wán méi liǎo	氵	
没意思	méi yì si	氵	
没辙	méi zhé	氵	
没准儿	méi zhǔn r	氵	
枚	Méi	木	
玫瑰	méi guī	王	
眉开眼笑	méi kāi yǎn xiào	目	
眉毛	méi mao	目	
煤矿	méi kuàng	火	
煤炭	méi tàn	火	
每当	měi dāng	母	
每逢	měi féng	母	
美德	Měi Dé	羊	
美观	měi guān	羊	
美化	měi huà	羊	
美景	měi jǐng	羊	
美满	měi mǎn	羊	
美妙	měi miào	羊	
美人	měi rén	羊	
美味	měi wèi	羊	
美中不足	měi zhōng bù zú	羊	
美滋滋	měi zī zī	羊	
魅力	mèi lì	鬼	
门当户对	mén dāng hù duì	门	
门槛	mén kǎn	门	
门铃	mén líng	门	
门路	mén lù	门	
闷	mēn	门	
萌发	méng fā	艹	
萌芽	méng yá	艹	
盟友	méng yǒu	皿	
朦胧	méng lóng	月	
猛烈	měng liè	犭	
猛然	měng rán	犭	
梦幻	mèng huàn	木	
弥补	mí bǔ	弓	
弥漫	mí màn	弓	
迷惑	mí huo	辶	
迷惑不解	mí huò bù jiě	辶	
迷恋	mí liàn	辶	
迷路	mí lù	辶	
迷失	mí shī	辶	
谜	mèi	讠	
谜底	mí dǐ	讠	
谜团	mí tuán	讠	
谜语	mí yǔ	讠	
秘方	mì fāng	禾	
秘诀	mì jué	禾	
密不可分	mì bù kě fēn	宀	
密度	mì dù	宀	
密封	mì fēng	宀	
密集	mì jí	宀	
蜜	mì	虫	
蜜蜂	mì fēng	虫	
蜜月	mì yuè	虫	
棉花	mián hua	木	
免	miǎn	儿	
免不了	miǎn bù liǎo	儿	
免除	miǎn chú	儿	
免疫	miǎn yì	儿	
免职	miǎn zhí	儿	
勉强	miǎn qiǎng	力	
缅怀	miǎn huái	纟	
面部	miàn bù	面	
面粉	miàn fěn	面	
面红耳赤	miàn hóng ěr chì	面	
面面俱到	miàn miàn jù dào	面	
面目全非	miàn mù quán fēi	面	
苗	Miáo	艹	
苗条	miáo tiao	艹	
苗头	miáo tou	艹	
描绘	miáo huì	扌	
瞄准	miáo zhǔn	目	
渺小	miǎo xiǎo	氵	
庙	miào	广	
庙会	miào huì	广	
灭绝	miè jué	火	
灭亡	miè wáng	火	
民办	mín bàn	民	
民俗	mín sú	民	
民用	mín yòng	民	
民众	mín zhòng	民	
敏捷	mǐn jié	攵	
敏锐	mǐn ruì	攵	
名副其实	míng fù qí shí	口	
名贵	míng guì	口	
名利	míng lì	口	
名气	míng qì	口	
名声	míng shēng	口	
名言	míng yán	口	
名著	míng zhù	口	
明朗	míng lǎng	日	
明媚	míng mèi	日	
明智	míng zhì	日	
铭记	míng jì	钅	
命名	mìng míng	口	
命题	mìng tí	口	
摸索	mō suo	扌	
模拟	mó nǐ	木	
磨合	mó hé	石	
磨难	mó nàn	石	
磨损	mó sǔn	石	
蘑菇	mó gu	艹	
魔鬼	mó guǐ	鬼	
魔术	mó shù	鬼	
抹	mā	扌	
末日	Mò rì	木	
陌生	mò shēng	阝	
莫非	mò fēi	艹	
莫过于	mò guò yú	艹	
莫名其妙	mò míng qí miào	艹	
漠然	mò rán	氵	
墨	Mò	土	
默读	mò dú	黑	
默默无闻	mò mò wú wén	黑	
默契	mò qì	黑	
谋害	móu hài	讠	
谋求	móu qiú	讠	
谋生	móu shēng	讠	
亩	mǔ	亠	
牡丹	Mǔ dan	牛	
木板	mù bǎn	木	
木材	mù cái	木	
木匠	mù jiàng	木	
木偶	mù ǒu	木	
目不转睛	mù bù zhuǎn jīng	目	
目的地	mù dì dì	目	
目瞪口呆	mù dèng kǒu dāi	目	
目睹	mù dǔ	目	
目录	mù lù	目	
目中无人	mù zhōng wú rén	目	
沐浴露	mù yù lù	氵	
牧场	mù chǎng	牛	
牧民	mù mín	牛	
募捐	mù juān	力	
墓碑	mù bēi	土	
墓地	mù dì	土	
幕	mù	巾	
幕后	mù hòu	巾	
穆斯林	Mù sī lín	禾	
拿手	ná shǒu	手	
哪知道	nǎ zhī dào	口	
纳闷儿	nà mèn r	纟	
纳入	nà rù	纟	
纳税	nà shuì	纟	
纳税人	nà shuì rén	纟	
乃	nǎi	丿	
乃至	nǎi zhì	丿	
耐	nài	而	
耐人寻味	nài rén xún wèi	而	
耐性	nài xìng	而	
南瓜	nán guā	十	
难处	nán chu	又	
难得一见	nán dé yī jiàn	又	
难点	nán diǎn	又	
难怪	nán guài	又	
难关	nán guān	又	
难堪	nán kān	又	
难说	nán shuō	又	
难为情	nán wéi qíng	又	
难以想象	nányǐxiǎngxiàng	又	
难以置信	nán yǐ zhì xìn	又	
挠	náo	扌	
恼羞成怒	nǎo xiū chéng nù	忄	
脑海	nǎo hǎi	⺼	
脑筋	nǎo jīn	⺼	
闹事	nào shì	门	
闹着玩儿	nào zhe wán r	门	
呐喊	nà hǎn	口	
内存	nèi cún	入	
内阁	nèi gé	入	
内涵	nèi hán	入	
内幕	nèi mù	入	
内向	nèi xiàng	入	
内行	nèi háng	入	
内需	nèi xū	入	
嫩	nèn	女	
能耗	néng hào	⺼	
能耐	néng nài	⺼	
能人	néng rén	⺼	
能源	néng yuán	⺼	
尼龙	ní lóng	尸	
泥潭	ní tán	氵	
泥土	ní tǔ	氵	
拟	nǐ	扌	
拟定	nǐ dìng	扌	
逆	nì	辶	
匿名	nì míng	匸	
年画	nián huà	干	
年迈	nián mài	干	
年限	nián xiàn	干	
年薪	nián xīn	干	
年夜饭	nián yè fàn	干	
年终	nián zhōng	干	
黏	nián	黍	
念念不忘	niàn niàn bù wàng	心	
念书	niàn shū	心	
念头	niàn tou	心	
酿造	niàng zào	酉	
娘	niáng	女	
鸟巢	niǎo cháo	鸟	
尿	niào	尸	
捏	niē	扌	
宁可	nìng kě	宀	
宁愿	nìng yuàn	宀	
拧	níng	扌	
凝固	níng gù	冫	
凝聚	níng jù	冫	
扭曲	niǔ qū	扌	
扭头	niǔ tóu	扌	
扭转	niǔ zhuǎn	扌	
纽带	niǔ dài	纟	
纽扣	niǔ kòu	纟	
农场	nóng chǎng	冖	
农历	nóng lì	冖	
农民工	nóng mín gōng	冖	
农作物	nóng zuò wù	冖	
浓厚	nóng hòu	氵	
浓缩	nóng suō	氵	
浓郁	nóng yù	氵	
浓重	nóng zhòng	氵	
弄虚作假	nòng xū zuò jiǎ	廾	
奴隶	nú lì	女	
女婿	nǚ xu	女	
暖烘烘	nuǎn hōng hōng	日	
虐待	nu:è dài	虍	
挪	nuó	扌	
诺言	nuò yán	讠	
哦	é	口	
殴打	ōu dǎ	殳	
呕吐	ǒu tù	口	
趴	pā	足	
拍板	pāi bǎn	扌	
拍卖	pāi mài	扌	
拍戏	pāi xì	扌	
徘徊	pái huái	彳	
排斥	pái chì	扌	
排放	pái fàng	扌	
排练	pái liàn	扌	
牌照	pái zhào	片	
派别	pài bié	氵	
派遣	pài qiǎn	氵	
攀	pān	手	
攀升	pān shēng	手	
盘算	pán suàn	皿	
判处	pàn chǔ	刂	
判定	pàn dìng	刂	
判决	pàn jué	刂	
叛逆	pàn nì	又	
盼	pàn	目	
庞大	páng dà	广	
旁观	páng guān	方	
抛	pāo	扌	
抛开	pāo kāi	扌	
抛弃	pāo qì	扌	
刨	bào	刂	
跑车	pǎo chē	足	
跑道	pǎo dào	足	
跑龙套	pǎo lóng tào	足	
泡沫	pào mò	氵	
胚胎	pēi tāi	⺼	
陪伴	péi bàn	阝	
陪葬	péi zàng	阝	
赔钱	péi qián	贝	
佩服	pèi fú	亻	
配件	pèi jiàn	酉	
配偶	pèi ǒu	酉	
配送	pèi sòng	酉	
配音	pèi yīn	酉	
喷泉	pēn quán	口	
抨击	pēng jī	扌	
烹调	pēng tiáo	灬	
蓬勃	péng bó	艹	
鹏程万里	péng chéng wàn lǐ	鸟	
膨胀	péng zhàng	⺼	
捧	pěng	扌	
捧场	pěng chǎng	扌	
碰钉子	pèng dīng zi	石	
碰巧	pèng qiǎo	石	
碰上	pèng shàng	石	
碰撞	pèng zhuàng	石	
批发	pī fā	扌	
批判	pī pàn	扌	
披露	pī lù	扌	
劈	pī	刀	
皮带	pí dài	皮	
疲惫	pí bèi	疒	
疲惫不堪	pí bèi bù kān	疒	
疲倦	pí juàn	疒	
疲劳	pí láo	疒	
脾	pí	⺼	
匹配	pǐ pèi	匸	
媲美	pì měi	女	
僻静	pì jìng	亻	
譬如	pì rú	言	
譬如说	pì rú shuō	言	
偏差	piān chā	亻	
偏方	piān fāng	亻	
偏见	piān jiàn	亻	
偏僻	piān pì	亻	
偏偏	piān piān	亻	
偏向	piān xiàng	亻	
偏远	piān yuǎn	亻	
篇幅	piān fu	⺮	
片段	piàn duàn	片	
片子	piān zi	片	
骗人	piàn rén	马	
飘	piāo	风	
票房	piào fáng	示	
漂	piāo	氵	
撇	piē	扌	
拼搏	pīn bó	扌	
拼命	pīn mìng	扌	
贫富	pín fù	贝	
贫穷	pín qióng	贝	
频率	pín lǜ	页	
频频	pín pín	页	
品尝	pǐn cháng	口	
品德	pǐn dé	口	
品位	pǐn wèi	口	
品行	pǐn xíng	口	
聘	pìn	耳	
聘任	pìn rèn	耳	
聘用	pìn yòng	耳	
乒乓球	pīng pāng qiú	丿	
平常心	píng cháng xīn	广	
平淡	píng dàn	广	
平和	Píng hé	广	
平价	píng jià	广	
平面	píng miàn	广	
平民	píng mín	广	
平日	píng rì	广	
平息	píng xī	广	
评定	píng dìng	讠	
评论员	píng lùn yuán	讠	
评判	píng pàn	讠	
评审	píng shěn	讠	
评委	píng wěi	讠	
凭借	píng jiè	几	
凭着	píng zhe	几	
凭证	píng zhèng	几	
瓶颈	píng jǐng	瓦	
萍水相逢	píng shuǐ xiāng féng	艹	
颇	Pō	页	
迫不及待	pò bù jí dài	辶	
迫害	pò hài	辶	
迫使	pò shǐ	辶	
破案	pò àn	石	
破除	pò chú	石	
破解	pò jiě	石	
破旧	pò jiù	石	
破裂	pò liè	石	
破灭	pò miè	石	
破碎	pò suì	石	
魄力	pò lì	鬼	
泼冷水	pō lěng shuǐ	氵	
扑克	pū kè	扌	
扑面而来	pū miàn ér lái	扌	
菩萨	Pú sà	艹	
朴实	pǔ shí	木	
朴素	pǔ sù	木	
普通人	pǔ tōng rén	日	
谱	pǔ	讠	
铺路	pū lù	钅	
瀑布	pù bù	氵	
曝光	bào guāng	日	
七嘴八舌	qī zuǐ bā shé	一	
沏	qī	氵	
凄凉	qī liáng	冫	
期盼	qī pàn	月	
欺骗	qī piàn	欠	
欺诈	qī zhà	欠	
漆	qī	氵	
齐心协力	qí xīn xié lì	齐	
其后	qí hòu	八	
其间	qí jiān	八	
奇花异草	qí huā yì cǎo	大	
奇迹	qí jì	大	
奇特	qí tè	大	
歧视	qí shì	止	
祈祷	qí dǎo	礻	
棋	qí	木	
棋子	qí zǐ	木	
旗袍	qí páo	方	
旗帜	qí zhì	方	
乞丐	qǐ gài	乙	
乞求	qǐ qiú	乙	
乞讨	qǐ tǎo	乙	
岂有此理	qǐ yǒu cǐ lǐ	山	
启迪	qǐ dí	口	
启蒙	qǐ méng	口	
启示	qǐ shì	口	
起步	qǐ bù	走	
起草	qǐ cǎo	走	
起程	qǐ chéng	走	
起初	qǐ chū	走	
起伏	qǐ fú	走	
起劲	qǐ jìn	走	
起跑线	qǐ pǎo xiàn	走	
起源	qǐ yuán	走	
气愤	qì fèn	气	
气管	qì guǎn	气	
气馁	qì něi	气	
气派	qì pài	气	
气泡	qì pào	气	
气魄	qì pò	气	
气势	qì shì	气	
气味	qì wèi	气	
气息	qì xī	气	
气质	qì zhì	气	
迄今	qì jīn	辶	
迄今为止	qì jīn wéi zhǐ	辶	
契机	qì jī	大	
契约	qì yuē	大	
器材	qì cái	口	
器械	qì xiè	口	
掐	qiā	扌	
恰到好处	qià dào hǎo chù	忄	
恰恰相反	qià qià xiāng fǎn	忄	
恰巧	qià qiǎo	忄	
恰如其分	qià rú qí fèn	忄	
洽谈	qià tán	氵	
千变万化	qiān biàn wàn huà	十	
千方百计	qiān fāng bǎi jì	十	
千家万户	qiān jiā wàn hù	十	
千军万马	qiān jūn wàn mǎ	十	
千钧一发	qiān jūn yī fà	十	
迁	qiān	辶	
迁就	qiān jiù	辶	
迁移	qiān yí	辶	
牵扯	qiān chě	大	
牵挂	qiān guà	大	
牵涉	qiān shè	大	
牵头	qiān tóu	大	
牵制	qiān zhì	大	
铅	qiān	钅	
谦逊	qiān xùn	讠	
签署	qiān shǔ	⺮	
前辈	qián bèi	刂	
前不久	qián bù jiǔ	刂	
前赴后继	qián fù hòu jì	刂	
前期	qián qī	刂	
前任	qián rèn	刂	
前所未有	qián suǒ wèi yǒu	刂	
前台	qián tái	刂	
前无古人	qián wú gǔ rén	刂	
前夕	qián xī	刂	
前线	qián xiàn	刂	
前沿	qián yán	刂	
前仰后合	qián yǎng hòu hé	刂	
前者	qián zhě	刂	
虔诚	qián chéng	虍	
钱财	qián cái	钅	
钳子	qián zi	钅	
潜能	qián néng	氵	
潜水	qián shuǐ	氵	
潜艇	qián tǐng	氵	
潜移默化	qián yí mò huà	氵	
潜在	qián zài	氵	
谴责	qiǎn zé	讠	
欠缺	qiàn quē	欠	
欠条	qiàn tiáo	欠	
歉意	qiàn yì	欠	
呛	qiāng	口	
枪毙	qiāng bì	木	
腔	qiāng	⺼	
强加	qiáng jiā	弓	
强劲	qiáng jìng	弓	
强项	qiáng xiàng	弓	
强行	qiáng xíng	弓	
强硬	qiáng yìng	弓	
强占	qiáng zhàn	弓	
强制	qiáng zhì	弓	
抢夺	qiǎng duó	扌	
抢劫	qiǎng jié	扌	
抢眼	qiǎng yǎn	扌	
敲边鼓	qiāo biān gǔ	攴	
敲诈	qiāo zhà	攴	
乔装	qiáo zhuāng	大	
瞧不起	qiáo bù qǐ	目	
巧合	qiǎo hé	工	
窍门	qiào mén	穴	
翘	qiáo	羽	
撬	qiào	扌	
且	qiě	一	
切除	qiē chú	刀	
切断	qiē duàn	刀	
切割	qiē gē	刀	
切身	qiè shēn	刀	
窃取	qiè qǔ	穴	
亲和力	qīn hé lì	立	
亲近	qīn jìn	立	
亲朋好友	qīn péng hǎo yǒu	立	
亲戚	qīn qi	立	
亲情	qīn qíng	立	
亲热	qīn rè	立	
亲身	qīn shēn	立	
亲生	qīn shēng	立	
亲手	qīn shǒu	立	
亲友	qīn yǒu	立	
侵略	qīn lu:è	亻	
侵害	qīn hài	亻	
侵权	qīn quán	亻	
侵占	qīn zhàn	亻	
钦佩	qīn pèi	钅	
勤工俭学	qín gōng jiǎn xué	力	
勤快	qín kuài	力	
勤劳	qín láo	力	
寝室	qǐn shì	宀	
青春期	qīng chūn qī	青	
青蛙	qīng wā	青	
轻而易举	qīng ér yì jǔ	车	
轻蔑	qīng miè	车	
轻微	qīng wēi	车	
轻型	qīng xíng	车	
倾家荡产	qīng jiā dàng chǎn	亻	
倾诉	qīng sù	亻	
倾听	qīng tīng	亻	
倾销	qīng xiāo	亻	
倾斜	qīng xié	亻	
清除	qīng chú	氵	
清脆	qīng cuì	氵	
清单	qīng dān	氵	
清淡	qīng dàn	氵	
清静	qīng jìng	氵	
清凉	qīng liáng	氵	
清明	Qīng míng	氵	
清晰	qīng xī	氵	
清新	Qīng xīn	氵	
清真寺	qīng zhēn sì	氵	
情	qíng	忄	
情报	qíng bào	忄	
情不自禁	qíng bù zì jīn	忄	
情调	qíng diào	忄	
情怀	qíng huái	忄	
情结	qíng jié	忄	
情侣	qíng lǚ	忄	
情人	qíng rén	忄	
情谊	qíng yì	忄	
情愿	qíng yuàn	忄	
请柬	qǐng jiǎn	讠	
请帖	qǐng tiě	讠	
庆典	qìng diǎn	广	
庆贺	qìng hè	广	
庆幸	qìng xìng	广	
丘陵	qiū líng	一	
囚犯	qiú fàn	囗	
求婚	qiú hūn	氺	
求救	qiú jiù	氺	
求学	qiú xué	氺	
求医	qiú yī	氺	
求证	qiú zhèng	氺	
求助	qiú zhù	氺	
曲	Qū	曰	
曲线	qū xiàn	曰	
曲折	qū zhé	曰	
驱动	qū dòng	马	
驱逐	qū zhú	马	
屈服	qū fú	尸	
趋于	qū yú	走	
取代	qǔ dài	又	
取缔	qǔ dì	又	
取而代之	qǔ ér dài zhī	又	
取经	qǔ jīng	又	
取决于	qǔ jué yú	又	
取暖	qǔ nuǎn	又	
取胜	qǔ shèng	又	
取笑	qǔ xiào	又	
娶	qǔ	女	
去除	qù chú	厶	
去处	qù chù	厶	
去向	qù xiàng	厶	
趣味	qù wèi	走	
圈套	quān tào	囗	
圈子	quān zi	囗	
全程	quán chéng	入	
全方位	quán fāng wèi	入	
全局	quán jú	入	
全力以赴	quán lì yǐ fù	入	
全能	quán néng	入	
全文	quán wén	入	
全心全意	quán xīn quán yì	入	
全长	quán cháng	入	
权衡	quán héng	木	
权威	quán wēi	木	
权益	quán yì	木	
拳	quán	手	
拳头	quán tou	手	
劝告	quàn gào	力	
劝说	quàn shuō	力	
劝阻	quàn zǔ	力	
缺口	quē kǒu	缶	
缺失	quē shī	缶	
缺席	quē xí	缶	
确切	què qiè	石	
确信	què xìn	石	
确凿	què záo	石	
确诊	què zhěn	石	
燃放	rán fàng	火	
燃气	rán qì	火	
燃油	rán yóu	火	
嚷	rǎng	口	
让步	ràng bù	讠	
饶	Ráo	饣	
饶恕	ráo shù	饣	
扰乱	rǎo luàn	扌	
绕行	rào xíng	纟	
惹	rě	心	
热潮	rè cháo	灬	
热带	rè dài	灬	
热气	rè qì	灬	
热气球	rè qì qiú	灬	
热腾腾	rè téng téng	灬	
热衷	rè zhōng	灬	
人次	rén cì	人	
人道	rén dào	人	
人格	rén gé	人	
人工智能	rén gōng zhì néng	人	
人均	rén jūn	人	
人品	rén pǐn	人	
人气	rén qì	人	
人情	rén qíng	人	
人身	rén shēn	人	
人事	rén shì	人	
人手	rén shǒu	人	
人体	rén tǐ	人	
人为	rén wéi	人	
人文	rén wén	人	
人行道	rén xíng dào	人	
人性	rén xìng	人	
人选	rén xuǎn	人	
人缘儿	rén yuán r	人	
人造	rén zào	人	
人质	rén zhì	人	
仁慈	rén cí	亻	
忍饥挨饿	rěn jī ái è	心	
忍耐	rěn nài	心	
忍心	rěn xīn	心	
认错	rèn cuò	讠	
认证	rèn zhèng	讠	
认知	rèn zhī	讠	
任命	rèn mìng	亻	
任期	rèn qī	亻	
任人宰割	rèn rén zǎi gē	亻	
任意	rèn yì	亻	
任职	rèn zhí	亻	
韧性	rèn xìng	韦	
日程	rì chéng	日	
日复一日	rì fù yī rì	日	
日后	rì hòu	日	
日前	rì qián	日	
日趋	rì qū	日	
日新月异	rì xīn yuè yì	日	
日益	rì yì	日	
荣获	róng huò	艹	
荣幸	róng xìng	艹	
荣誉	róng yù	艹	
容光焕发	róng guāng huàn fā	宀	
容量	róng liàng	宀	
容纳	róng nà	宀	
容忍	róng rěn	宀	
容许	róng xǔ	宀	
容颜	róng yán	宀	
溶解	róng jiě	氵	
融	róng	鬲	
融化	róng huà	鬲	
融洽	róng qià	鬲	
冗长	rǒng cháng	冖	
柔和	róu hé	木	
柔软	róu ruǎn	木	
揉	róu	扌	
如果说	rú guǒ shuō	女	
如实	rú shí	女	
如意	rú yì	女	
如愿以偿	rú yuàn yǐ cháng	女	
如醉如痴	rú zuì rú chī	女	
儒家	Rú jiā	亻	
儒学	Rú xué	亻	
入场	rù chǎng	入	
入场券	rù chǎng quàn	入	
入境	rù jìng	入	
入侵	rù qīn	入	
入手	rù shǒu	入	
入选	rù xuǎn	入	
软弱	ruǎn ruò	车	
软实力	ruǎn shí lì	车	
瑞雪	ruì xuě	王	
润	rùn	氵	
若干	ruò gān	艹	
弱点	ruò diǎn	弓	
弱势	ruò shì	弓	
撒	sā	扌	
撒谎	sā huǎng	扌	
赛车	sài chē	贝	
赛跑	sài pǎo	贝	
三番五次	sān fān wǔ cì	一	
三角	sān jiǎo	一	
三维	sān wéi	一	
散布	sàn bù	攵	
散发	sàn fā	攵	
桑拿	sāng ná	木	
嗓子	sǎng zi	口	
丧生	sàng shēng	十	
骚乱	sāo luàn	马	
骚扰	sāo rǎo	马	
扫除	sǎo chú	扌	
扫描	sǎo miáo	扌	
扫墓	sǎo mù	扌	
扫兴	sǎo xìng	扌	
嫂子	sǎo zi	女	
僧人	sēng rén	亻	
杀害	shā hài	木	
杀手	shā shǒu	木	
沙龙	shā lóng	氵	
沙滩	shā tān	氵	
纱	shā	纟	
刹车	shā chē	刂	
砂糖	shā táng	石	
鲨鱼	shā yú	鱼	
傻瓜	shǎ guā	亻	
筛	shāi	⺮	
筛选	shāi xuǎn	⺮	
晒太阳	shài tài yáng	日	
山川	shān chuān	山	
山顶	shān dǐng	山	
山冈	shān gāng	山	
山岭	shān lǐng	山	
山路	shān lù	山	
山寨	shān zhài	山	
删	shān	刂	
删除	shān chú	刂	
煽动	shān dòng	火	
闪烁	shǎn shuò	门	
善	shàn	口	
善意	shàn yì	口	
擅长	shàn cháng	扌	
擅自	shàn zì	扌	
膳食	shàn shí	⺼	
赡养	shàn yǎng	贝	
伤残	shāng cán	亻	
伤感	shāng gǎn	亻	
伤痕	shāng hén	亻	
伤脑筋	shāng nǎo jīn	亻	
伤势	shāng shì	亻	
商贩	shāng fàn	口	
商贾	shāng gǔ	口	
商讨	shāng tǎo	口	
上报	shàng bào	一	
上场	shàng chǎng	一	
上调	shàng tiáo	一	
上方	shàng fāng	一	
上岗	shàng gǎng	一	
上火	shàng huǒ	一	
上空	shàng kōng	一	
上流	shàng liú	一	
上期	shàng qī	一	
上任	shàng rèn	一	
上述	shàng shù	一	
上司	shàng si	一	
上诉	shàng sù	一	
上头	shàng tóu	一	
上限	shàng xiàn	一	
上旬	shàng xún	一	
上瘾	shàng yǐn	一	
上映	shàng yìng	一	
上游	shàng yóu	一	
尚	Shàng	⺌	
尚未	shàng wèi	⺌	
捎	shāo	扌	
烧毁	shāo huǐ	火	
烧烤	shāo kǎo	火	
稍后	shāo hòu	禾	
稍候	shāo hòu	禾	
稍稍	shāo shāo	禾	
少不了	shǎo bu liǎo	小	
少见	shǎo jiàn	小	
少量	shǎo liàng	小	
少林寺	Shào lín Sì	小	
少女	shào nǚ	小	
少有	shǎo yǒu	小	
奢侈	shē chǐ	大	
奢望	shē wàng	大	
设	shè	讠	
设定	shè dìng	讠	
设法	shè fǎ	讠	
社会主义	shè huì zhǔ yì	礻	
社交	shè jiāo	礻	
社论	shè lùn	礻	
社团	shè tuán	礻	
涉嫌	shè xián	氵	
摄氏度	Shè shì dù	扌	
申办	shēn bàn	田	
申报	shēn bào	田	
申领	shēn lǐng	田	
伸手	shēn shǒu	亻	
伸缩	shēn suō	亻	
伸张	shēn zhāng	亻	
身不由己	shēn bù yóu jǐ	身	
身价	shēn jià	身	
身躯	shēn qū	身	
身心	shēn xīn	身	
身影	shēn yǐng	身	
身子	shēn zi	身	
绅士	shēn shì	纟	
深奥	shēn ào	氵	
深切	shēn qiè	氵	
深情	shēn qíng	氵	
深入人心	shēn rù rén xīn	氵	
深受	shēn shòu	氵	
深思	shēn sī	氵	
深信	shēn xìn	氵	
深夜	shēn yè	氵	
深远	shēn yuǎn	氵	
甚至于	shèn zhì yú	甘	
神气	shén qì	礻	
神圣	shén shèng	礻	
神态	shén tài	礻	
神仙	shén xiān	礻	
审	shěn	宀	
审定	shěn dìng	宀	
审核	shěn hé	宀	
审美	shěn měi	宀	
审判	shěn pàn	宀	
审批	shěn pī	宀	
审视	shěn shì	宀	
肾	shèn	⺼	
渗	shèn	氵	
渗透	shèn tòu	氵	
慎重	shèn zhòng	忄	
升温	shēng wēn	十	
生机	shēng jī	生	
生理	shēng lǐ	生	
生命线	shēng mìng xiàn	生	
生怕	shēng pà	生	
生平	shēng píng	生	
生前	shēng qián	生	
生死	shēng sǐ	生	
生态	shēng tài	生	
生物	shēng wù	生	
生效	shēng xiào	生	
生涯	shēng yá	生	
生硬	shēng yìng	生	
生育	shēng yù	生	
声称	shēng chēng	士	
声望	shēng wàng	士	
声誉	shēng yù	士	
牲畜	shēng chù	牛	
绳子	shéng zi	纟	
省略	shěng lu:è	目	
省事	shěng shì	目	
圣贤	shèng xián	土	
胜出	shèng chū	⺼	
胜任	shèng rèn	⺼	
盛	Shèng	皿	
盛大	shèng dà	皿	
盛会	shèng huì	皿	
盛开	shèng kāi	皿	
盛气凌人	shèng qì líng rén	皿	
剩余	shèng yú	刂	
尸体	shī tǐ	尸	
失传	shī chuán	大	
失控	shī kòng	大	
失利	shī lì	大	
失恋	shī liàn	大	
失灵	shī líng	大	
失落	shī luò	大	
失眠	shī mián	大	
失明	shī míng	大	
失效	shī xiào	大	
失业率	shī yè lǜ	大	
失踪	shī zōng	大	
师范	shī fàn	巾	
师长	shī zhǎng	巾	
师资	shī zī	巾	
施工	shī gōng	方	
施加	shī jiā	方	
施行	shī xíng	方	
施压	shī yā	方	
狮子	Shī zǐ	犭	
湿度	shī dù	氵	
湿润	shī rùn	氵	
十字路口	shí zì lù kǒu	十	
时不时	shí bù shí	日	
时段	shí duàn	日	
时隔	shí gé	日	
时好时坏	shí hǎo shí huài	日	
时间表	shí jiān biǎo	日	
时空	shí kōng	日	
时髦	shí máo	日	
时尚	shí shàng	日	
时速	shí sù	日	
实地	shí dì	宀	
实话	shí huà	宀	
实话实说	shí huà shí shuō	宀	
实况	shí kuàng	宀	
实事求是	shí shì qiú shì	宀	
实体	shí tǐ	宀	
实物	shí wù	宀	
实质	shí zhì	宀	
食宿	shí sù	食	
食用	shí yòng	食	
史无前例	shǐ wú qián lì	口	
使唤	shǐ huan	亻	
使命	shǐ mìng	亻	
使者	shǐ zhě	亻	
士气	shì qì	士	
世代	shì dài	一	
世故	shì gù	一	
世界级	shì jiè jí	一	
世袭	shì xí	一	
市场经济	shì chǎng jīng jì	巾	
示威	shì wēi	示	
示意	shì yì	示	
似曾相识	sì céng xiāng shí	亻	
似是而非	sì shì ér fēi	亻	
事迹	shì jì	亅	
事态	shì tài	亅	
事务	shì wù	亅	
事务所	shì wù suǒ	亅	
事项	shì xiàng	亅	
事宜	shì yí	亅	
侍候	shì hòu	亻	
势必	shì bì	力	
势不可当	shì bù kě dāng	力	
势头	shì tóu	力	
视察	shì chá	见	
视角	shì jiǎo	见	
视觉	shì jué	见	
视力	shì lì	见	
视线	shì xiàn	见	
视野	shì yě	见	
试探	shì tàn	讠	
试行	shì xíng	讠	
试用	shì yòng	讠	
试用期	shì yòng qī	讠	
是非	shì fēi	日	
柿子	shì zi	木	
适度	shì dù	辶	
适量	shì liàng	辶	
适时	shì shí	辶	
适宜	shì yí	辶	
逝世	shì shì	辶	
释放	shì fàng	釆	
嗜好	shì hào	口	
识别	shí bié	讠	
收复	shōu fù	攵	
收据	shōu jù	攵	
收敛	shōu liǎn	攵	
收留	shōu liú	攵	
收买	shōu mǎi	攵	
收视率	shōu shì lǜ	攵	
收缩	shōu suō	攵	
收支	shōu zhī	攵	
手臂	shǒu bì	手	
手册	shǒu cè	手	
手动	shǒu dòng	手	
手脚	shǒu jiǎo	手	
手帕	shǒu pà	手	
手枪	shǒu qiāng	手	
手势	shǒu shì	手	
手术室	shǒu shù shì	手	
手头	shǒu tóu	手	
手腕	shǒu wàn	手	
手艺	shǒu yì	手	
手掌	shǒu zhǎng	手	
守候	shǒu hòu	宀	
守护	shǒu hù	宀	
守株待兔	shǒu zhū dài tù	宀	
首创	shǒu chuàng	首	
首府	shǒu fǔ	首	
首批	shǒu pī	首	
首饰	shǒu shì	首	
首要	shǒu yào	首	
寿命	shòu mìng	寸	
受过	shòu guò	又	
受害	shòu hài	又	
受害人	shòu hài rén	又	
受贿	shòu huì	又	
受惊	shòu jīng	又	
受苦	shòu kǔ	又	
受理	shòu lǐ	又	
受骗	shòu piàn	又	
受益	shòu yì	又	
售价	shòu jià	口	
售票	shòu piào	口	
授权	shòu quán	扌	
授予	shòu yǔ	扌	
书橱	shū chú	丨	
书籍	shū jí	丨	
书记	shū ji	丨	
书面	shū miàn	丨	
书写	shū xiě	丨	
抒情	shū qíng	扌	
枢纽	shū niǔ	木	
梳	shū	木	
梳理	shū lǐ	木	
梳子	shū zi	木	
疏导	shū dǎo	疋	
疏忽	shū hu	疋	
疏散	shū sàn	疋	
疏通	shū tōng	疋	
舒畅	shū chàng	舌	
输家	shū jiā	车	
输送	shū sòng	车	
输血	shū xuè	车	
输液	shū yè	车	
赎	shú	贝	
属性	shǔ xìng	尸	
暑期	shǔ qī	日	
曙光	shǔ guāng	日	
束缚	shù fù	木	
树立	shù lì	木	
树木	shù mù	木	
树梢	shù shāo	木	
树荫	shù yīn	木	
树枝	shù zhī	木	
竖	shù	立	
数额	shù é	攵	
数据库	shù jù kù	攵	
刷新	shuā xīn	刂	
耍	Shuǎ	而	
耍赖	shuǎ lài	而	
衰减	shuāi jiǎn	衣	
衰竭	shuāi jié	衣	
衰老	shuāi lǎo	衣	
衰弱	shuāi ruò	衣	
衰退	shuāi tuì	衣	
摔跤	shuāi jiāo	扌	
甩	shuǎi	用	
拴	shuān	扌	
涮	shuàn	氵	
双胞胎	shuāng bāo tāi	又	
双边	shuāng biān	又	
双向	shuāng xiàng	又	
双赢	shuāng yíng	又	
双重	shuāng chóng	又	
霜	shuāng	雨	
爽快	shuǎng kuai	爻	
谁知道	shéi zhī dào	讠	
水槽	shuǐ cáo	水	
水稻	shuǐ dào	水	
水管	shuǐ guǎn	水	
水壶	shuǐ hú	水	
水货	shuǐ huò	水	
水晶	shuǐ jīng	水	
水利	shuǐ lì	水	
水灵灵	shuǐ líng líng	水	
水龙头	shuǐ lóng tóu	水	
水落石出	shuǐ luò shí chū	水	
水面	shuǐ miàn	水	
水手	shuǐ shǒu	水	
水温	shuǐ wēn	水	
水域	shuǐ yù	水	
水源	shuǐ yuán	水	
水涨船高	shuǐ zhǎng chuán gāo	水	
水准	shuǐ zhǔn	水	
税收	shuì shōu	禾	
税务	shuì wù	禾	
睡袋	shuì dài	目	
顺便	shùn biàn	页	
顺差	shùn chā	页	
顺畅	shùn chàng	页	
顺从	shùn cóng	页	
顺理成章	shùn lǐ chéng zhāng	页	
顺路	shùn lù	页	
顺其自然	shùn qí zì rán	页	
顺势	shùn shì	页	
顺手	shùn shǒu	页	
顺心	shùn xīn	页	
顺应	shùn yìng	页	
顺着	shùn zhe	页	
瞬间	shùn jiān	目	
说白了	shuō bái le	讠	
说不上	shuō bu shàng	讠	
说到底	shuō dào dǐ	讠	
说道	shuō dào	讠	
说干就干	shuō gàn jiù gàn	讠	
说谎	shuō huǎng	讠	
说老实话	shuō lǎo shi huà	讠	
说起来	shuō qǐlái	讠	
说情	shuō qíng	讠	
说闲话	shuō xián huà	讠	
说真的	shuō zhēn de	讠	
硕果	shuò guǒ	石	
丝	sī	一	
丝绸	sī chóu	一	
丝毫	sī háo	一	
司法	sī fǎ	口	
司空见惯	sī kōng jiàn guàn	口	
司令	sī lìng	口	
私房钱	sī fáng qián	禾	
私家车	sī jiā chē	禾	
私立	sī lì	禾	
私事	sī shì	禾	
私下	sī xià	禾	
私营	sī yíng	禾	
私有	sī yǒu	禾	
私自	sī zì	禾	
思路	sī lù	心	
思念	sī niàn	心	
思前想后	sī qián xiǎng hòu	心	
思索	sī suǒ	心	
撕	sī	扌	
死心	sǐ xīn	歹	
死心塌地	sǐ xīn tā dì	歹	
四合院	sì hé yuàn	囗	
四季	sì jì	囗	
四面八方	sì miàn bā fāng	囗	
寺庙	sì miào	寸	
饲料	sì liào	饣	
饲养	sì yǎng	饣	
松绑	sōng bǎng	木	
松弛	sōng chí	木	
耸立	sǒng lì	耳	
送别	sòng bié	辶	
搜查	sōu chá	扌	
搜集	sōu jí	扌	
搜救	sōu jiù	扌	
搜寻	sōu xún	扌	
艘	sōu	舟	
苏醒	sū xǐng	艹	
酥	sū	酉	
俗	sú	亻	
俗话	sú huà	亻	
俗话说	sú huà shuō	亻	
俗语	sú yǔ	亻	
素	sù	糸	
素不相识	sù bù xiāng shí	糸	
素材	sù cái	糸	
素描	sù miáo	糸	
素食	sù shí	糸	
素养	sù yǎng	糸	
塑造	sù zào	土	
诉苦	sù kǔ	讠	
诉说	sù shuō	讠	
诉讼	sù sòng	讠	
蒜	suàn	艹	
算计	suàn ji	⺮	
算盘	suàn pán	⺮	
算账	suàn zhàng	⺮	
虽说	suī shuō	虫	
随处可见	suí chù kě jiàn	阝	
随大溜	suí dà liù	阝	
随机	suí jī	阝	
随即	suí jí	阝	
随身	suí shēn	阝	
随时随地	suí shí suí dì	阝	
随心所欲	suí xīn suǒ yù	阝	
遂心	suì xīn	辶	
隧道	suì dào	阝	
损	sǔn	扌	
损坏	sǔn huài	扌	
损人利己	sǔn rén lì jǐ	扌	
损伤	sǔn shāng	扌	
缩	suō	纟	
缩水	suō shuǐ	纟	
缩影	suō yǐng	纟	
所属	suǒ shǔ	户	
所谓	suǒ wèi	户	
所作所为	suǒ zuò suǒ wéi	户	
索赔	suǒ péi	糸	
索取	suǒ qǔ	糸	
索性	suǒ xìng	糸	
锁定	suǒ dìng	钅	
他人	tā rén	亻	
塌	tā	土	
拓宽	tuò kuān	扌	
拓展	tuò zhǎn	扌	
踏上	tà shàng	足	
胎	tāi	⺼	
胎儿	tāi ér	⺼	
台球	tái qiú	口	
太极	Tài jí	大	
太极拳	tài jí quán	大	
太平	Tài píng	大	
泰斗	tài dǒu	氺	
贪	tān	贝	
贪婪	tān lán	贝	
贪玩儿	tān wánr5	贝	
贪污	tān wū	贝	
摊	tān	扌	
瘫	tān	疒	
瘫痪	tān huàn	疒	
坛	tán	土	
谈不上	tán bu shàng	讠	
谈到	tán dào	讠	
谈论	tán lùn	讠	
谈起	tán qǐ	讠	
痰	tán	疒	
坦白	tǎn bái	土	
坦诚	tǎn chéng	土	
坦克	tǎn kè	土	
坦率	tǎn shuài	土	
坦然	tǎn rán	土	
毯子	tǎn zi	毛	
炭	tàn	火	
探	tàn	扌	
探测	tàn cè	扌	
探亲	tàn qīn	扌	
探求	tàn qiú	扌	
探望	tàn wàng	扌	
探险	tàn xiǎn	扌	
碳	tàn	石	
汤圆	tāng yuán	氵	
堂	táng	土	
糖果	táng guǒ	米	
糖尿病	táng niào bìng	米	
倘若	tǎng ruò	亻	
淌	tǎng	氵	
烫	tàng	火	
掏钱	tāo qián	扌	
滔滔不绝	tāo tāo bù jué	氵	
逃避	táo bì	辶	
逃生	táo shēng	辶	
逃亡	táo wáng	辶	
陶瓷	táo cí	阝	
陶冶	táo yě	阝	
陶醉	táo zuì	阝	
淘	táo	氵	
淘气	táo qì	氵	
淘汰	táo tài	氵	
讨	tǎo	讠	
讨好	tǎo hǎo	讠	
讨价还价	tǎo jià huán jià	讠	
讨人喜欢	tǎo rén xǐ huan	讠	
特产	tè chǎn	牛	
特例	tè lì	牛	
特权	tè quán	牛	
特邀	tè yāo	牛	
特长	tè cháng	牛	
特制	tè zhì	牛	
特质	tè zhì	牛	
腾	téng	⺼	
藤椅	téng yǐ	艹	
剔除	tī chú	刂	
梯子	tī zi	木	
提拔	tí bá	扌	
提防	dī fang	扌	
提炼	tí liàn	扌	
提名	tí míng	扌	
提速	tí sù	扌	
提心吊胆	tí xīn diào dǎn	扌	
提议	tí yì	扌	
提早	tí zǎo	扌	
体谅	tǐ liàng	亻	
体面	tǐ miàn	亻	
体能	tǐ néng	亻	
体贴	tǐ tiē	亻	
体温	tǐ wēn	亻	
体系	tǐ xì	亻	
体制	tǐ zhì	亻	
体质	tǐ zhì	亻	
剃	tì	刂	
替换	tì huàn	曰	
替身	tì shēn	曰	
天地	tiān dì	大	
天鹅	tiān é	大	
天分	tiān fèn	大	
天赋	tiān fù	大	
天经地义	tiān jīng dì yì	大	
天平	tiān píng	大	
天桥	Tiān qiáo	大	
天生	tiān shēng	大	
天使	tiān shǐ	大	
天线	tiān xiàn	大	
天性	tiān xìng	大	
天长地久	tiān cháng dì jiǔ	大	
天主教	Tiān zhǔ jiào	大	
添加	tiān jiā	氵	
甜美	tián měi	甘	
甜蜜	tián mì	甘	
甜头	tián tou	甘	
填补	tián bǔ	土	
填充	tián chōng	土	
填写	tián xiě	土	
舔	tiǎn	舌	
挑起	tiǎo qǐ	扌	
挑剔	tiāo ti	扌	
挑衅	tiǎo xìn	扌	
条款	tiáo kuǎn	木	
条例	tiáo lì	木	
条约	tiáo yuē	木	
跳槽	tiào cáo	足	
跳动	tiào dòng	足	
跳伞	tiào sǎn	足	
跳跃	tiào yuè	足	
帖子	tiě zi	巾	
贴近	tiē jìn	贝	
贴切	tiē qiè	贝	
听从	tīng cóng	口	
听话	tīng huà	口	
停车位	tíng chē wèi	亻	
停电	tíng diàn	亻	
停顿	tíng dùn	亻	
停放	tíng fàng	亻	
停泊	tíng bó	亻	
停业	tíng yè	亻	
通畅	tōng chàng	辶	
通车	tōng chē	辶	
通风	tōng fēng	辶	
通告	tōng gào	辶	
通缉	tōng jī	辶	
通顺	tōng shùn	辶	
通俗	tōng sú	辶	
通通	tōng tōng	辶	
通往	tōng wǎng	辶	
通宵	tōng xiāo	辶	
通行证	tōng xíng zhèng	辶	
同伴	tóng bàn	口	
同步	tóng bù	口	
同等	tóng děng	口	
同感	tóng gǎn	口	
同伙	tóng huǒ	口	
同类	tóng lèi	口	
同盟	tóng méng	口	
同年	tóng nián	口	
同人	tóng rén	口	
同志	tóng zhì	口	
同舟共济	tóng zhōu gòng jì	口	
铜	tóng	钅	
统筹	tǒng chóu	纟	
统统	tǒng tǒng	纟	
统治	tǒng zhì	纟	
捅	tǒng	扌	
桶	tǒng	木	
筒	tǒng	⺮	
痛心	tòng xīn	疒	
偷看	tōu kàn	亻	
偷窥	tōu kuī	亻	
偷懒	tōu lǎn	亻	
头部	tóu bù	大	
头顶	tóu dǐng	大	
头号	tóu hào	大	
头条	Tóu tiáo	大	
头头是道	tóu tóu shì dào	大	
头衔	tóu xián	大	
头晕	tóu yūn	大	
投奔	tóu bèn	扌	
投稿	tóu gǎo	扌	
投机	tóu jī	扌	
投降	tóu xiáng	扌	
投射	tóu shè	扌	
投身	tóu shēn	扌	
透彻	tòu chè	辶	
透过	tòu guò	辶	
透气	tòu qì	辶	
透支	tòu zhī	辶	
凸	tū	凵	
凸显	tū xiǎn	凵	
秃	tū	禾	
突发	tū fā	穴	
突击	tū jī	穴	
突破口	tū pò kǒu	穴	
突如其来	tū rú qí lái	穴	
图表	tú biǎo	囗	
图像	tú xiàng	囗	
图形	tú xíng	囗	
图纸	tú zhǐ	囗	
徒步	tú bù	彳	
屠杀	tú shā	尸	
土匪	tǔ fěi	土	
土壤	tǔ rǎng	土	
土生土长	tǔ shēng tǔ zhǎng	土	
涂	Tú	氵	
团伙	tuán huǒ	囗	
团聚	tuán jù	囗	
团员	tuán yuán	囗	
团圆	tuán yuán	囗	
推测	tuī cè	扌	
推辞	tuī cí	扌	
推断	tuī duàn	扌	
推翻	tuī fān	扌	
推荐	tuī jiàn	扌	
推理	tuī lǐ	扌	
推敲	tuī qiāo	扌	
推算	tuī suàn	扌	
推卸	tuī xiè	扌	
推选	tuī xuǎn	扌	
推移	tuī yí	扌	
颓废	tuí fèi	页	
退回	tuì huí	辶	
退却	tuì què	辶	
退让	tuì ràng	辶	
退缩	tuì suō	辶	
退休金	tuì xiū jīn	辶	
退学	tuì xué	辶	
退役	tuì yì	辶	
屯	tún	屮	
托付	tuō fù	扌	
拖累	tuō lěi	扌	
拖欠	tuō qiàn	扌	
拖延	tuō yán	扌	
脱节	tuō jié	⺼	
脱口而出	tuō kǒu ér chū	⺼	
脱落	tuō luò	⺼	
脱身	tuō shēn	⺼	
脱颖而出	tuō yǐng ér chū	⺼	
驮	tuó	马	
妥	tuǒ	女	
妥当	tuǒ dang	女	
妥善	tuǒ shàn	女	
妥协	tuǒ xié	女	
唾液	tuò yè	口	
挖掘	wā jué	扌	
挖苦	wā kǔ	扌	
瓦	wǎ	瓦	
歪	wāi	止	
歪曲	wāi qū	止	
外表	wài biǎo	夕	
外公	wài gōng	夕	
外号	wài hào	夕	
外籍	wài jí	夕	
外贸	wài mào	夕	
外貌	wài mào	夕	
外婆	wài pó	夕	
外企	wài qǐ	夕	
外星人	wài xīng rén	夕	
外行	wài háng	夕	
外形	wài xíng	夕	
外援	wài yuán	夕	
丸	wán	丶	
完备	wán bèi	宀	
完毕	wán bì	宀	
完蛋	wán dàn	宀	
完好	wán hǎo	宀	
玩耍	wán shuǎ	王	
玩意儿	wán yì r	王	
顽固	wán gù	页	
挽	wǎn	扌	
挽回	wǎn huí	扌	
挽救	wǎn jiù	扌	
惋惜	wǎn xī	忄	
晚间	wǎn jiān	日	
晚年	wǎn nián	日	
晚期	wǎn qī	日	
万分	wàn fēn	一	
万古长青	wàn gǔ cháng qīng	一	
万能	wàn néng	一	
万万	wàn wàn	一	
万无一失	wàn wú yī shī	一	
汪洋	wāng yáng	氵	
亡羊补牢	wáng yáng bǔ láo	亠	
王国	wáng guó	王	
王牌	wáng pái	王	
网点	wǎng diǎn	网	
网民	wǎng mín	网	
往常	wǎng cháng	彳	
往返	wǎng fǎn	彳	
往日	wǎng rì	彳	
往事	wǎng shì	彳	
妄想	wàng xiǎng	女	
忘不了	wàng bù liǎo	心	
忘掉	wàng diào	心	
旺	wàng	日	
旺季	wàng jì	日	
旺盛	wàng shèng	日	
望	wàng	月	
望远镜	wàng yuǎn jìng	月	
危及	wēi jí	㔾	
危急	wēi jí	㔾	
威风	wēi fēng	女	
威力	wēi lì	女	
威慑	wēi shè	女	
威信	Wēi xìn	女	
萎缩	wěi suō	艹	
微不足道	wēi bù zú dào	彳	
微观	wēi guān	彳	
微妙	wēi miào	彳	
微弱	wēi ruò	彳	
微型	wēi xíng	彳	
围墙	wéi qiáng	囗	
违背	wéi bèi	辶	
违约	wéi yuē	辶	
违章	wéi zhāng	辶	
唯	wéi	口	
唯独	wéi dú	口	
伪造	wěi zào	亻	
伪装	wěi zhuāng	亻	
尾气	wěi qì	尸	
尾声	wěi shēng	尸	
纬度	wěi dù	纟	
委屈	wěi qu	女	
委婉	wěi wǎn	女	
委员	wěi yuán	女	
委员会	wěi yuán huì	女	
卫视	wèi shì	乛	
为人	wéi rén	丶	
未	wèi	木	
未成年人	wèi chéng nián rén	木	
未经	wèi jīng	木	
未免	wèi miǎn	木	
未知数	wèi zhī shù	木	
位子	wèi zi	亻	
味精	wèi jīng	口	
畏惧	wèi jù	田	
畏缩	wèi suō	田	
胃口	wèi kǒu	⺼	
喂养	wèi yǎng	口	
慰劳	wèi láo	心	
温度计	wēn dù jì	氵	
温泉	Wēn quán	氵	
温柔	wēn róu	氵	
温室	wēn shì	氵	
温习	wēn xí	氵	
温馨	wēn xīn	氵	
瘟疫	wēn yì	疒	
文	Wén	文	
文具	wén jù	文	
文科	wén kē	文	
文盲	wén máng	文	
文凭	wén píng	文	
文人	wén rén	文	
文物	wén wù	文	
文献	wén xiàn	文	
文雅	wén yǎ	文	
闻名	wén míng	门	
蚊帐	wén zhàng	虫	
蚊子	wén zi	虫	
吻	wěn	口	
吻合	wěn hé	口	
紊乱	wěn luàn	糸	
稳固	wěn gù	禾	
稳健	wěn jiàn	禾	
稳妥	wěn tuǒ	禾	
稳重	wěn zhòng	禾	
问卷	wèn juàn	门	
问世	wèn shì	门	
窝	wō	穴	
卧	wò	臣	
污秽	wū huì	氵	
呜咽	wū yè	口	
巫婆	wū pó	工	
屋顶	wū dǐng	尸	
无比	wú bǐ	无	
无不	wú bù	无	
无偿	wú cháng	无	
无敌	wú dí	无	
无恶不作	wú è bù zuò	无	
无非	wú fēi	无	
无辜	wú gū	无	
无故	wú gù	无	
无关紧要	wú guān jǐn yào	无	
无话可说	wú huà kě shuō	无	
无济于事	wú jì yú shì	无	
无家可归	wú jiā kě guī	无	
无精打采	wú jīng dǎ cǎi	无	
无可奉告	wú kě fèng gào	无	
无可厚非	wú kě hòu fēi	无	
无可奈何	wú kě nài hé	无	
无理	wú lǐ	无	
无力	wú lì	无	
无论如何	wú lùn rú hé	无	
无能	wú néng	无	
无能为力	wú néng wéi lì	无	
无情	wú qíng	无	
无情无义	wú qíng wú yì	无	
无穷	wú qióng	无	
无私	wú sī	无	
无所事事	wú suǒ shì shì	无	
无所作为	wú suǒ zuò wéi	无	
无条件	wú tiáo jiàn	无	
无微不至	wú wēi bù zhì	无	
无线	wú xiàn	无	
无线电	wú xiàn diàn	无	
无形	wú xíng	无	
无形中	wú xíng zhōng	无	
无须	wú xū	无	
无意	wú yì	无	
无忧无虑	wú yōu wú lǜ	无	
无缘	wú yuán	无	
无知	wú zhī	无	
无足轻重	wú zú qīng zhòng	无	
五花八门	wǔ huā bā mén	二	
五星级	wǔ xīng jí	二	
武力	wǔ lì	止	
武装	wǔ zhuāng	止	
侮辱	wǔ rǔ	亻	
捂	wǔ	扌	
舞厅	wǔ tīng	舛	
勿	wù	勹	
物流	wù liú	牛	
物体	wù tǐ	牛	
物证	wù zhèng	牛	
物资	wù zī	牛	
误差	wù chā	讠	
误导	wù dǎo	讠	
误区	wù qū	讠	
雾	wù	雨	
务必	wù bì	夂	
务实	wù shí	夂	
吸纳	xī nà	口	
吸取	xī qǔ	口	
昔日	xī rì	日	
稀	xī	禾	
稀罕	xī han	禾	
稀奇	xī qí	禾	
稀少	xī shǎo	禾	
锡	xī	钅	
熄火	xī huǒ	火	
熙熙攘攘	xī xī rǎng rǎng	灬	
嬉笑	xī xiào	女	
膝盖	xī gài	⺼	
习俗	xí sú	冫	
席	Xí	巾	
席位	xí wèi	巾	
袭击	xí jī	龙	
媳妇	xí fù	女	
洗涤剂	xǐ dí jì	氵	
洗礼	xǐ lǐ	氵	
喜出望外	xǐ chū wàng wài	口	
喜好	xǐ hào	口	
喜酒	xǐ jiǔ	口	
喜怒哀乐	xǐ nù āi lè	口	
喜庆	xǐ qìng	口	
喜事	xǐ shì	口	
喜糖	xǐ táng	口	
喜洋洋	xǐ yáng yáng	口	
喜悦	xǐ yuè	口	
细腻	xì nì	纟	
细微	xì wēi	纟	
细心	xì xīn	纟	
息息相关	xī xī xiāng guān	心	
虾	há	虫	
瞎	xiā	目	
侠义	xiá yì	亻	
峡谷	xiá gǔ	山	
狭隘	xiá ài	犭	
狭小	xiá xiǎo	犭	
狭窄	xiá zhǎi	犭	
下场	xià chǎng	一	
下调	xià diào	一	
下跌	xià diē	一	
下岗	xià gǎng	一	
下功夫	xià gōng fu	一	
下海	xià hǎi	一	
下级	xià jí	一	
下决心	xià jué xīn	一	
下令	xià lìng	一	
下落	xià luò	一	
下期	xià qī	一	
下棋	xià qí	一	
下山	xià shān	一	
下手	xià shǒu	一	
下属	xià shǔ	一	
下台	xià tái	一	
下乡	xià xiāng	一	
下旬	xià xún	一	
下一代	xià yī dài	一	
下意识	xià yì shí	一	
下游	xià yóu	一	
下坠	xià zhuì	一	
吓唬	xià hu	口	
吓人	xià rén	口	
夏令营	xià lìng yíng	夊	
先例	xiān lì	儿	
先天	xiān tiān	儿	
纤维	xiān wéi	纟	
掀	xiān	扌	
掀起	xiān qǐ	扌	
鲜活	xiān huó	鱼	
鲜美	xiān měi	鱼	
鲜血	xiān xuè	鱼	
弦	xián	弓	
衔接	xián jiē	彳	
嫌弃	xián qì	女	
嫌疑	xián yí	女	
显而易见	xiǎn ér yì jiàn	日	
显赫	xiǎn hè	日	
显示器	xiǎn shì qì	日	
显现	xiǎn xiàn	日	
显眼	xiǎn yǎn	日	
现成	xiàn chéng	王	
现任	xiàn rèn	王	
现行	xiàn xíng	王	
线条	xiàn tiáo	纟	
限	xiàn	阝	
限定	xiàn dìng	阝	
限度	xiàn dù	阝	
限于	xiàn yú	阝	
宪法	xiàn fǎ	宀	
陷	xiàn	阝	
陷阱	xiàn jǐng	阝	
馅儿	xiàn r	饣	
羡慕	xiàn mù	羊	
献血	xiàn xuè	犬	
腺	xiàn	⺼	
仙鹤	xiān hè	亻	
仙女	xiān nǚ	亻	
乡亲	xiāng qīn	幺	
乡下	xiāng xia	幺	
相伴	xiāng bàn	目	
相比之下	xiāng bǐ zhī xià	目	
相差	xiāng chà	目	
相传	xiāng chuán	目	
相当于	xiāng dāng yú	目	
相对	xiāng duì	目	
相对而言	xiāng duì ér yán	目	
相辅相成	xiāng fǔ xiāng chéng	目	
相继	xiāng jì	目	
相连	xiāng lián	目	
相识	xiāng shí	目	
相提并论	xiāng tí bìng lùn	目	
相通	xiāng tōng	目	
相依为命	xiāng yī wéi mìng	目	
相遇	xiāng yù	目	
相约	xiāng yuē	目	
香料	xiāng liào	香	
香水	xiāng shuǐ	香	
香味	xiāng wèi	香	
香烟	xiāng yān	香	
香油	xiāng yóu	香	
镶	xiāng	钅	
镶嵌	xiāng qiàn	钅	
详尽	xiáng jìn	讠	
祥和	xiáng hé	礻	
享	xiǎng	亠	
享有	xiǎng yǒu	亠	
响亮	xiǎng liàng	口	
响起	xiǎng qǐ	口	
响应	xiǎng yìng	口	
想方设法	xiǎng fāng shè fǎ	心	
向来	xiàng lái	口	
向往	xiàng wǎng	口	
向着	xiàng zhe	口	
项链	xiàng liàn	页	
像样	xiàng yàng	亻	
橡胶	xiàng jiāo	木	
橡皮	xiàng pí	木	
消	xiāo	氵	
消沉	xiāo chén	氵	
消遣	xiāo qiǎn	氵	
萧条	xiāo tiáo	艹	
销	xiāo	钅	
销毁	xiāo huǐ	钅	
销量	xiāo liàng	钅	
潇洒	xiāo sǎ	氵	
小丑	xiǎo chǒu	小	
小贩	xiǎo fàn	小	
小看	xiǎo kàn	小	
小康	Xiǎo kāng	小	
小路	xiǎo lù	小	
小品	xiǎo pǐn	小	
小气	xiǎo qì	小	
小区	xiǎo qū	小	
小曲	xiǎo qǔ	小	
小人	xiǎo rén	小	
小提琴	xiǎo tí qín	小	
小溪	xiǎo xī	小	
小心翼翼	xiǎo xīn yì yì	小	
小卒	xiǎo zú	小	
孝敬	xiào jìng	子	
孝顺	xiào shùn	子	
肖像	xiào xiàng	⺼	
效仿	xiào fǎng	攵	
效力	xiào lì	攵	
效益	xiào yì	攵	
效应	xiào yìng	攵	
协定	xié dìng	十	
协同	xié tóng	十	
协作	xié zuò	十	
邪	xié	阝	
邪恶	xié è	阝	
挟持	xié chí	扌	
携带	xié dài	扌	
携手	xié shǒu	扌	
写照	xiě zhào	冖	
泄	xiè	氵	
泄漏	xiè lòu	氵	
泄露	xiè lù	氵	
泄密	xiè mì	氵	
泄气	xiè qì	氵	
泻	xiè	氵	
卸	xiè	卩	
心爱	xīn ài	心	
心安理得	xīn ān lǐ dé	心	
心病	xīn bìng	心	
心肠	xīn cháng	心	
心得	xīn dé	心	
心慌	xīn huāng	心	
心急如焚	xīn jí rú fén	心	
心里话	xīn li huà	心	
心灵手巧	xīn líng shǒu qiǎo	心	
心目	xīn mù	心	
心声	xīn shēng	心	
心事	xīn shì	心	
心思	xīn si	心	
心酸	xīn suān	心	
心想事成	xīn xiǎng shì chéng	心	
心胸	xīn xiōng	心	
心血	xīn xuè	心	
心眼儿	xīn yǎn r	心	
心意	xīn yì	心	
芯片	xīn piàn	艹	
辛勤	xīn qín	辛	
辛酸	xīn suān	辛	
欣慰	xīn wèi	欠	
欣喜	xīn xǐ	欠	
欣欣向荣	xīn xīn xiàng róng	欠	
新潮	xīn cháo	斤	
新陈代谢	xīn chén dài xiè	斤	
新房	xīn fáng	斤	
新款	xīn kuǎn	斤	
新奇	xīn qí	斤	
新生	xīn shēng	斤	
新式	xīn shì	斤	
新手	xīn shǒu	斤	
新颖	xīn yǐng	斤	
信贷	xìn dài	亻	
信件	xìn jiàn	亻	
信赖	xìn lài	亻	
信誉	xìn yù	亻	
星座	xīng zuò	日	
猩猩	xīng xing	犭	
腥	xīng	⺼	
刑法	xíng fǎ	刂	
行家	háng jiā	行	
行列	háng liè	行	
行情	háng qíng	行	
行使	xíng shǐ	行	
行政	xíng zhèng	行	
行走	xíng zǒu	行	
形形色色	xíng xíng sè sè	彡	
形影不离	xíng yǐng bù lí	彡	
醒来	xǐng lái	酉	
醒目	xǐng mù	酉	
醒悟	xǐng wù	酉	
兴奋剂	xīng fèn jì	八	
兴高采烈	xìng gāo cǎi liè	八	
兴建	xīng jiàn	八	
兴起	xīng qǐ	八	
兴致	xìng zhì	八	
姓氏	xìng shì	女	
幸存	xìng cún	干	
幸好	xìng hǎo	干	
幸亏	xìng kuī	干	
幸免	xìng miǎn	干	
性价比	xìng jià bǐ	忄	
性命	xìng mìng	忄	
性情	xìng qíng	忄	
凶残	xiōng cán	凵	
凶恶	xiōng è	凵	
凶狠	xiōng hěn	凵	
凶猛	xiōng měng	凵	
汹涌	xiōng yǒng	氵	
胸膛	xiōng táng	⺼	
胸有成竹	xiōng yǒu chéng zhú	⺼	
雄厚	xióng hòu	隹	
休克	xiū kè	亻	
休眠	xiū mián	亻	
休想	xiū xiǎng	亻	
休养	xiū yǎng	亻	
修补	xiū bǔ	亻	
修订	xiū dìng	亻	
修路	xiū lù	亻	
修长	xiū cháng	亻	
修正	xiū zhèng	亻	
羞愧	xiū kuì	羊	
秀丽	xiù lì	禾	
秀美	xiù měi	禾	
绣	xiù	纟	
袖手旁观	xiù shǒu páng guān	衤	
锈	xiù	钅	
嗅觉	xiù jué	口	
须	xū	彡	
虚	xū	虍	
虚构	xū gòu	虍	
虚幻	xū huàn	虍	
虚假	xū jiǎ	虍	
虚拟	xū nǐ	虍	
虚弱	xū ruò	虍	
虚伪	xū wěi	虍	
需	xū	雨	
徐徐	xú xú	彳	
许	Xǔ	讠	
许可证	xǔ kě zhèng	讠	
旭日	xù rì	日	
序	xù	广	
序幕	xù mù	广	
叙述	xù shù	又	
续	xù	纟	
酗酒	xù jiǔ	酉	
絮叨	xù dao	糸	
宣称	xuān chēng	宀	
宣读	xuān dú	宀	
宣告	xuān gào	宀	
宣誓	xuān shì	宀	
宣泄	xuān xiè	宀	
宣言	xuān yán	宀	
宣扬	xuān yáng	宀	
喧哗	xuān huá	口	
喧闹	xuān nào	口	
玄	xuán	玄	
玄机	xuán jī	玄	
悬挂	xuán guà	心	
悬念	xuán niàn	心	
悬殊	xuán shū	心	
悬崖	xuán yá	心	
旋律	xuán lǜ	方	
旋涡	xuán wō	方	
选民	xuǎn mín	辶	
选项	xuǎn xiàng	辶	
选用	xuǎn yòng	辶	
炫耀	xuàn yào	火	
削	xiāo	刂	
削弱	xuē ruò	刂	
靴子	xuē zi	革	
穴位	xué wèi	穴	
学历	xué lì	子	
学士	xué shì	子	
学说	xué shuō	子	
学堂	xué táng	子	
学业	xué yè	子	
学艺	xué yì	子	
学子	xué zǐ	子	
雪山	xuě shān	雨	
雪上加霜	xuě shàng jiā shuāng	雨	
血脉	xuè mài	血	
血栓	xuè shuān	血	
血压	xuè yā	血	
血缘	xuè yuán	血	
勋章	xūn zhāng	力	
熏	xūn	灬	
熏陶	xūn táo	灬	
寻	xún	彐	
寻常	xún cháng	彐	
寻觅	xún mì	彐	
巡逻	xún luó	巛	
驯	xùn	马	
循序渐进	xún xù jiàn jìn	彳	
逊色	xùn sè	辶	
训	xùn	讠	
丫头	yā tou	丨	
压倒	yā dǎo	厂	
压缩	yā suō	厂	
压抑	yā yì	厂	
压制	yā zhì	厂	
押	yā	扌	
鸦雀无声	yā què wú shēng	鸟	
牙齿	yá chǐ	牙	
牙膏	yá gāo	牙	
芽	yá	艹	
哑	yā	口	
烟囱	yān cōng	火	
烟火	yān huǒ	火	
淹	yān	氵	
延	Yán	廴	
延缓	yán huǎn	廴	
延误	yán wu	廴	
严谨	yán jǐn	一	
严禁	yán jìn	一	
严峻	yán jùn	一	
严密	yán mì	一	
言辞	yán cí	言	
言论	yán lùn	言	
言行	yán xíng	言	
岩石	yán shí	山	
沿岸	yán àn	氵	
沿途	yán tú	氵	
沿线	yán xiàn	氵	
炎热	yán rè	火	
炎症	yán zhèng	火	
研讨	yán tǎo	石	
阎王	Yán wáng	门	
衍生	yǎn shēng	行	
掩盖	yǎn gài	扌	
掩护	yǎn hù	扌	
掩饰	yǎn shì	扌	
眼红	yǎn hóng	目	
眼界	yǎn jiè	目	
眼色	yǎn sè	目	
眼神	yǎn shén	目	
眼下	yǎn xià	目	
演变	yǎn biàn	氵	
演播室	yǎn bō shì	氵	
演技	yǎn jì	氵	
演练	yǎn liàn	氵	
演示	yǎn shì	氵	
演说	yǎn shuō	氵	
演习	yǎn xí	氵	
演戏	yǎn xì	氵	
演艺圈	yǎn yì quān	氵	
演绎	yǎn yì	氵	
厌烦	yàn fán	厂	
厌倦	yàn juàn	厂	
咽	yān	口	
咽喉	yān hóu	口	
艳丽	yàn lì	色	
验	yàn	马	
验收	yàn shōu	马	
验证	yàn zhèng	马	
焰火	yàn huǒ	火	
燕子	yàn zi	灬	
秧歌	yāng ge	禾	
扬	Yáng	扌	
阳性	yáng xìng	阝	
杨树	yáng shù	木	
洋溢	yáng yì	氵	
养活	yǎng huo	丷	
养老金	yǎng lǎo jīn	丷	
养老院	yǎng lǎo yuàn	丷	
养生	yǎng shēng	丷	
养殖	yǎng zhí	丷	
氧	yǎng	气	
痒	yǎng	疒	
样本	yàng běn	木	
样品	yàng pǐn	木	
妖怪	yāo guài	女	
邀	yāo	辶	
窑	yáo	穴	
谣言	yáo yán	讠	
摇摆	yáo bǎi	扌	
摇滚	yáo gǔn	扌	
摇晃	yáo huàng	扌	
摇篮	yáo lán	扌	
摇摇欲坠	yáo yáo yù zhuì	扌	
遥控	yáo kòng	辶	
遥远	yáo yuǎn	辶	
药材	yào cái	艹	
药方	yào fāng	艹	
要不	yào bù	覀	
要不是	yào bu shì	覀	
要点	yào diǎn	覀	
要害	yào hài	覀	
要紧	yào jǐn	覀	
要领	yào lǐng	覀	
要命	yào mìng	覀	
要强	yào qiáng	覀	
钥匙	yào shi	钅	
耀眼	yào yǎn	羽	
椰子	yē zi	木	
也就是说	yě jiù shì shuō	乚	
野餐	yě cān	里	
野炊	yě chuī	里	
野蛮	yě mán	里	
野兽	yě shòu	里	
野外	yě wài	里	
野心	yě xīn	里	
野营	yě yíng	里	
业	Yè	一	
业绩	yè jì	一	
夜班	yè bān	夕	
夜市	yè shì	夕	
夜晚	yè wǎn	夕	
夜校	yè xiào	夕	
夜以继日	yè yǐ jì rì	夕	
夜总会	yè zǒng huì	夕	
液晶	yè jīng	氵	
液体	yè tǐ	氵	
一把手	yī bǎ shǒu	一	
一不小心	yī bù xiǎo xīn	一	
一成不变	yī chéng bù biàn	一	
一筹莫展	yī chóu mò zhǎn	一	
一大早	yī dà zǎo	一	
一动不动	yī dòng bù dòng	一	
一度	yī dù	一	
一帆风顺	yī fān fēng shùn	一	
一概	yī gài	一	
一概而论	yī gài ér lùn	一	
一干二净	yī gān èr jìng	一	
一个劲儿	yī gè jìn r	一	
一鼓作气	yī gǔ zuò qì	一	
一锅粥	yī guō zhōu	一	
一晃	yī huǎng	一	
一回事	yī huí shì	一	
一技之长	yī jì zhī cháng	一	
一家人	yī jiā rén	一	
一经	yī jīng	一	
一举	yī jǔ	一	
一举一动	yī jǔ yī dòng	一	
一卡通	Yī kǎ tōng	一	
一揽子	yī lǎn zi	一	
一连	yī lián	一	
一连串	yī lián chuàn	一	
一毛不拔	yī máo bù bá	一	
一面	yī miàn	一	
一目了然	yī mù liǎo rán	一	
一年到头	yī nián dào tóu	一	
一旁	yī páng	一	
一如既往	yī rú jì wǎng	一	
一刹那	yī chà nà	一	
一声不吭	yī shēng bù kēng	一	
一事无成	yī shì wú chéng	一	
一手	yī shǒu	一	
一瞬间	yī shùn jiān	一	
一塌糊涂	yī tā hú tu	一	
一体	yī tǐ	一	
一天到晚	yī tiān dào wǎn	一	
一头	yī tóu	一	
一味	yī wèi	一	
一无所有	yī wú suǒ yǒu	一	
一无所知	yī wú suǒ zhī	一	
一系列	yī xì liè	一	
一线	yī xiàn	一	
一心	yī xīn	一	
一心一意	yī xīn yī yì	一	
一言不发	yī yán bù fā	一	
一言一行	yī yán yī xíng	一	
一眼	yī yǎn	一	
一一	yī yī	一	
一应俱全	yī yīng jù quán	一	
一早	yī zǎo	一	
一长一短	yī cháng yī duǎn	一	
一阵	yī zhèn	一	
伊斯兰教	Yī sī lán jiào	亻	
衣食住行	yī shí zhù xíng	衣	
医务	yī wù	匸	
依	yī	亻	
依托	yī tuō	亻	
依依不舍	yī yī bù shě	亻	
仪表	yí biǎo	亻	
怡然自得	yí rán zì dé	忄	
姨	yí	女	
移交	yí jiāo	禾	
移植	yí zhí	禾	
遗留	yí liú	辶	
遗弃	yí qì	辶	
遗体	yí tǐ	辶	
遗忘	yí wàng	辶	
遗物	yí wù	辶	
遗愿	yí yuàn	辶	
遗址	yí zhǐ	辶	
遗嘱	yí zhǔ	辶	
疑点	yí diǎn	疋	
疑惑	yí huò	疋	
疑虑	yí lǜ	疋	
以	Yǐ	人	
以免	yǐ miǎn	人	
以身作则	yǐ shēn zuò zé	人	
以至于	yǐ zhì yú	人	
以致	yǐ zhì	人	
矣	yǐ	矢	
倚	yǐ	亻	
义工	yì gōng	丿	
议	yì	讠	
议程	yì chéng	讠	
议会	yì huì	讠	
议员	yì yuán	讠	
亦	yì	亠	
屹立	yì lì	山	
异口同声	yì kǒu tóng shēng	廾	
异想天开	yì xiǎng tiān kāi	廾	
异性	yì xìng	廾	
异议	yì yì	廾	
抑扬顿挫	yì yáng dùn cuò	扌	
抑郁	yì yù	扌	
抑郁症	yì yù zhèng	扌	
抑制	yì zhì	扌	
译	yì	讠	
易拉罐	yì lā guàn	日	
疫苗	yì miáo	疒	
益处	yì chu	皿	
意料	yì liào	心	
意料之外	yì liào zhī wài	心	
意图	yì tú	心	
意向	yì xiàng	心	
溢	yì	氵	
毅力	yì lì	殳	
毅然	yì rán	殳	
因人而异	yīn rén ér yì	囗	
阴暗	yīn àn	阝	
阴性	yīn xìng	阝	
音响	yīn xiǎng	音	
殷勤	yīn qín	殳	
银幕	yín mù	钅	
引发	yǐn fā	弓	
引经据典	yǐn jīng jù diǎn	弓	
引领	yǐn lǐng	弓	
引擎	yǐn qíng	弓	
引人入胜	yǐn rén rù shèng	弓	
引人注目	yǐn rén zhù mù	弓	
引入	yǐn rù	弓	
引用	yǐn yòng	弓	
引诱	yǐn yòu	弓	
饮水	yǐn shuǐ	饣	
饮用水	yǐn yòng shuǐ	饣	
隐蔽	yǐn bì	阝	
隐患	yǐn huàn	阝	
隐瞒	yǐn mán	阝	
隐情	yǐn qíng	阝	
隐身	yǐn shēn	阝	
隐形	yǐn xíng	阝	
隐性	yǐn xìng	阝	
隐约	yǐn yuē	阝	
瘾	yǐn	疒	
印刷术	yìn shuā shù	卩	
印章	yìn zhāng	卩	
印证	yìn zhèng	卩	
应酬	yìng chou	广	
应付	yìng fu	广	
应聘	yìng pìn	广	
应邀	yìng yāo	广	
应有尽有	yīng yǒu jìn yǒu	广	
英镑	Yīng bàng	艹	
英俊	yīng jùn	艹	
婴儿	yīng ér	女	
鹰	yīng	鸟	
迎	yíng	辶	
迎合	yíng hé	辶	
盈利	yíng lì	皿	
荧光	yíng guāng	艹	
营救	yíng jiù	艹	
营造	yíng zào	艹	
赢家	yíng jiā	贝	
影像	yǐng xiàng	彡	
映	yìng	日	
硬币	yìng bì	石	
硬朗	yìng lǎng	石	
硬盘	yìng pán	石	
拥护	yōng hù	扌	
拥挤	yōng jǐ	扌	
庸俗	yōng sú	广	
永不	yǒng bù	水	
永恒	yǒng héng	水	
永久	yǒng jiǔ	水	
勇往直前	yǒng wǎng zhí qián	力	
勇于	yǒng yú	力	
涌	chōng	氵	
涌入	yǒng rù	氵	
涌现	yǒng xiàn	氵	
踊跃	yǒng yuè	足	
用餐	yòng cān	用	
用功	yòng gōng	用	
用力	yòng lì	用	
用人	yòng rén	用	
用意	yòng yì	用	
优	yōu	亻	
优化	yōu huà	亻	
优雅	yōu yǎ	亻	
优异	yōu yì	亻	
优越	yōu yuè	亻	
忧愁	yōu chóu	忄	
忧虑	yōu lǜ	忄	
忧郁	yōu yù	忄	
悠久	yōu jiǔ	心	
悠闲	yōu xián	心	
尤为	yóu wéi	尢	
由此看来	yóu cǐ kàn lái	田	
由此可见	yóu cǐ kě jiàn	田	
由来	yóu lái	田	
由衷	yóu zhōng	田	
犹如	yóu rú	犭	
犹豫不决	yóu yù bù jué	犭	
邮编	yóu biān	阝	
邮政	yóu zhèng	阝	
油画	yóu huà	氵	
游船	yóu chuán	氵	
游览	yóu lǎn	氵	
有朝一日	yǒu zhāo yī rì	月	
有待	yǒu dài	月	
有的放矢	yǒu dì fàng shǐ	月	
有机	yǒu jī	月	
有口无心	yǒu kǒu wú xīn	月	
有两下子	yǒu liǎng xià zi	月	
有声有色	yǒu shēng yǒu sè	月	
有所	yǒu suǒ	月	
有所不同	yǒu suǒ bù tóng	月	
有望	yǒu wàng	月	
有效期	yǒu xiào qī	月	
有幸	yǒu xìng	月	
有序	yǒu xù	月	
有益	yǒu yì	月	
有意	yǒu yì	月	
有助于	yǒu zhù yú	月	
幼稚	yòu zhì	幺	
诱饵	yòu ěr	讠	
诱发	yòu fā	讠	
诱惑	yòu huò	讠	
诱人	yòu rén	讠	
友情	yǒu qíng	又	
友人	yǒu rén	又	
友善	yǒu shàn	又	
余	Yú	人	
余地	yú dì	人	
余额	yú é	人	
渔船	yú chuán	氵	
渔民	yú mín	氵	
逾期	yú qī	辶	
愚蠢	yú chǔn	心	
愚公移山	yú gōng yí shān	心	
舆论	yú lùn	车	
与此同时	yǔ cǐ tóng shí	一	
与否	yǔ fǒu	一	
与其	yǔ qí	一	
与日俱增	yǔ rì jù zēng	一	
与时俱进	yǔ shí jù jìn	一	
与众不同	yǔ zhòng bù tóng	一	
予以	yǔ yǐ	亅	
宇宙	yǔ zhòu	宀	
语气	yǔ qì	讠	
浴室	yù shì	氵	
预定	yù dìng	页	
预感	yù gǎn	页	
预告	yù gào	页	
预见	yù jiàn	页	
预料	yù liào	页	
预赛	yù sài	页	
预示	yù shì	页	
预售	yù shòu	页	
预算	yù suàn	页	
预先	yù xiān	页	
预言	yù yán	页	
预兆	yù zhào	页	
欲望	yù wàng	欠	
寓言	yù yán	宀	
寓意	yù yì	宀	
遇难	yù nàn	辶	
遇上	yù shàng	辶	
遇险	yù xiǎn	辶	
愈合	yù hé	心	
愈来愈	yù lái yù	心	
愈演愈烈	yù yǎn yù liè	心	
冤	yuān	冖	
冤枉	yuān wang	冖	
渊源	yuān yuán	氵	
元老	yuán lǎo	儿	
元首	yuán shǒu	儿	
元宵节	Yuán xiāo jié	儿	
原本	yuán běn	厂	
原材料	yuán cái liào	厂	
原创	yuán chuàng	厂	
原地	yuán dì	厂	
原型	yuán xíng	厂	
原汁原味	yuán zhī yuán wèi	厂	
原装	yuán zhuāng	厂	
圆形	yuán xíng	囗	
缘分	yuán fèn	纟	
源泉	yuán quán	氵	
源头	yuán tóu	氵	
源于	yuán yú	氵	
源源不断	yuán yuán bù duàn	氵	
远程	yuǎn chéng	辶	
远见	yuǎn jiàn	辶	
远近闻名	yuǎn jìn wén míng	辶	
怨恨	yuàn hèn	心	
怨气	yuàn qì	心	
怨言	yuàn yán	心	
院士	yuàn shì	阝	
曰	yuē	曰	
约定俗成	yuē dìng sú chéng	纟	
月初	yuè chū	月	
月票	yuè piào	月	
岳父	yuè fù	山	
岳母	yuè mǔ	山	
悦耳	yuè ěr	忄	
阅历	yuè lì	门	
越发	yuè fā	走	
越过	yuè guò	走	
晕倒	yūn dǎo	日	
陨石	yǔn shí	阝	
孕妇	yùn fù	子	
孕育	yùn yù	子	
运河	yùn hé	辶	
运送	yùn sòng	辶	
运营	yùn yíng	辶	
运转	yùn zhuǎn	辶	
酝酿	yùn niàng	酉	
韵味	yùn wèi	音	
蕴藏	yùn cáng	艹	
蕴涵	yùn hán	艹	
杂技	zá jì	木	
杂交	zá jiāo	木	
杂乱无章	zá luàn wú zhāng	木	
砸	zá	石	
栽	zāi	木	
栽培	zāi péi	木	
宰	zǎi	宀	
再度	zài dù	冂	
再现	zài xiàn	冂	
在线	zài xiàn	土	
在意	zài yì	土	
在职	zài zhí	土	
载体	zài tǐ	戈	
攒	cuán	扌	
暂	zàn	日	
赞不绝口	zàn bù jué kǒu	贝	
赞美	zàn měi	贝	
赞叹	zàn tàn	贝	
赞叹不已	zàn tàn bù yǐ	贝	
赞同	zàn tóng	贝	
赞许	zàn xǔ	贝	
赞扬	zàn yáng	贝	
葬	zàng	艹	
葬礼	zàng lǐ	艹	
遭殃	zāo yāng	辶	
凿	záo	凵	
早年	zǎo nián	日	
早日	zǎo rì	日	
枣	zǎo	木	
造福	zào fú	辶	
造假	zào jiǎ	辶	
造价	zào jià	辶	
造就	zào jiù	辶	
造纸术	zào zhǐ shù	辶	
噪声	zào shēng	口	
噪音	zào yīn	口	
则	zé	刂	
责备	zé bèi	贝	
责怪	zé guài	贝	
责任感	zé rèn gǎn	贝	
贼	zéi	贝	
增收	zēng shōu	土	
增添	zēng tiān	土	
扎根	zhā gēn	扌	
渣子	zhā zi	氵	
闸	zhá	门	
眨眼	zhǎ yǎn	目	
诈骗	zhà piàn	讠	
榨	zhà	木	
窄	zhǎi	穴	
债务	zhài wù	亻	
沾	zhān	氵	
沾光	zhān guāng	氵	
粘	nián	米	
瞻仰	zhān yǎng	目	
斩	zhǎn	车	
斩草除根	zhǎn cǎo chú gēn	车	
展出	zhǎn chū	尸	
展览会	zhǎn lǎn huì	尸	
展望	zhǎn wàng	尸	
盏	zhǎn	皿	
崭新	zhǎn xīn	山	
占卜	zhān bǔ	⺊	
占用	zhàn yòng	⺊	
站立	zhàn lì	立	
绽放	zhàn fàng	纟	
蘸	zhàn	艹	
张灯结彩	zhāng dēng jié cǎi	弓	
张贴	zhāng tiē	弓	
张扬	Zhāng Yáng	弓	
长辈	zhǎng bèi	长	
长达	cháng dá	长	
长期以来	cháng qī yǐ lái	长	
长相	zhǎng xiàng	长	
长效	cháng xiào	长	
长征	Cháng zhēng	长	
长足	cháng zú	长	
掌管	zhǎng guǎn	手	
帐篷	zhàng peng	巾	
帐子	zhàng zi	巾	
胀	zhàng	⺼	
账单	zhàng dān	贝	
账号	zhàng hào	贝	
招标	zhāo biāo	扌	
招待	zhāo dài	扌	
招待会	zhāo dài huì	扌	
招揽	zhāo lǎn	扌	
招募	zhāo mù	扌	
招牌	zhāo pai	扌	
招收	zhāo shōu	扌	
招数	zhāo shù	扌	
爪子	zhuǎ zi	爪	
沼泽	zhǎo zé	氵	
召集	zhào jí	口	
兆头	zhào tou	儿	
照办	zhào bàn	灬	
照常	zhào cháng	灬	
照例	zhào lì	灬	
照料	zhào liào	灬	
照明	zhào míng	灬	
罩	zhào	罒	
肇事	zhào shì	聿	
遮	zhē	辶	
遮盖	zhē gài	辶	
折叠	zhé dié	扌	
折合	zhé hé	扌	
折扣	zhé kòu	扌	
折磨	zhé mó	扌	
折射	zhé shè	扌	
折腾	zhē teng	扌	
这会儿	zhè huì r	辶	
这样一来	zhè yàng yī lái	辶	
着力	zhuó lì	目	
着落	zhuó luò	目	
着迷	zháo mí	目	
着实	zhuó shí	目	
着手	zhuó shǒu	目	
着想	zhuó xiǎng	目	
着眼	zhuó yǎn	目	
着眼于	zhuóyǎn yú	目	
着重	zhuó zhòng	目	
针锋相对	zhēn fēng xiāng duì	钅	
针灸	zhēn jiǔ	钅	
侦察	zhēn chá	亻	
珍藏	zhēn cáng	王	
珍视	zhēn shì	王	
珍重	zhēn zhòng	王	
真假	zhēn jiǎ	目	
真空	zhēn kōng	目	
真情	zhēn qíng	目	
真是的	zhēn shi de	目	
真心	zhēn xīn	目	
真挚	zhēn zhì	目	
诊所	zhěn suǒ	讠	
枕头	zhěn tou	木	
阵容	zhèn róng	阝	
阵营	zhèn yíng	阝	
振奋	zhèn fèn	扌	
振兴	Zhèn xīng	扌	
振作	zhèn zuò	扌	
镇定	zhèn dìng	钅	
震	zhèn	雨	
震动	zhèn dòng	雨	
震撼	zhèn hàn	雨	
争吵	zhēng chǎo	亅	
争端	zhēng duān	亅	
争分夺秒	zhēng fēn duó miǎo	亅	
争光	zhēng guāng	亅	
争气	zhēng qì	亅	
争先恐后	zhēng xiān kǒng hòu	亅	
争执	zhēng zhí	亅	
征	zhēng	彳	
征集	zhēng jí	彳	
征收	zhēng shōu	彳	
挣扎	zhēng zhá	扌	
睁	zhēng	目	
蒸	zhēng	艹	
拯救	zhěng jiù	扌	
整合	zhěng hé	攵	
整洁	zhěng jié	攵	
整数	zhěng shù	攵	
正面	zhèng miàn	止	
正能量	zhèng néng liàng	止	
正视	zhèng shì	止	
正直	zhèng zhí	止	
正宗	zhèng zōng	止	
证人	zhèng rén	讠	
郑重	zhèng zhòng	阝	
症结	zhēng jié	疒	
之	zhī	丿	
之所以	zhī suǒ yǐ	丿	
支票	zhī piào	支	
支柱	zhī zhù	支	
汁	zhī	氵	
芝麻	zhī ma	艹	
芝士	zhī shì	艹	
知己	zhī jǐ	矢	
知觉	zhī jué	矢	
知名度	zhī míng dù	矢	
知识分子	zhī shi fèn zǐ	矢	
知足	zhī zú	矢	
肢体	zhī tǐ	⺼	
脂肪	zhī fáng	⺼	
执法	zhí fǎ	扌	
执意	zhí yì	扌	
执照	zhí zhào	扌	
执着	zhí zhuó	扌	
直奔	zhí bèn	目	
直达	zhí dá	目	
直观	zhí guān	目	
直径	zhí jìng	目	
直觉	zhí jué	目	
直视	zhí shì	目	
直至	zhí zhì	目	
值钱	zhí qián	亻	
职权	zhí quán	耳	
职业病	zhí yè bìng	耳	
职员	zhí yuán	耳	
止步	zhǐ bù	止	
止咳	zhǐ ké	止	
止血	zhǐ xuè	止	
旨在	zhǐ zài	日	
指点	zhǐ diǎn	扌	
指教	zhǐ jiào	扌	
指令	zhǐ lìng	扌	
指南	zhǐ nán	扌	
指南针	zhǐ nán zhēn	扌	
指手画脚	zhǐ shǒu huà jiǎo	扌	
指望	zhǐ wàng	扌	
指向	zhǐ xiàng	扌	
指引	zhǐ yǐn	扌	
至此	zhì cǐ	至	
至关重要	zhì guān zhòng yào	至	
志气	zhì qì	心	
制	zhì	刂	
制裁	zhì cái	刂	
制服	zhì fú	刂	
制品	zhì pǐn	刂	
制止	zhì zhǐ	刂	
治学	zhì xué	氵	
治愈	zhì yù	氵	
质地	zhì dì	厂	
质朴	zhì pǔ	厂	
质问	zhì wèn	厂	
质疑	zhì yí	厂	
秩序	zhì xù	禾	
致	zhì	至	
致辞	zhì cí	至	
致富	zhì fù	至	
致敬	zhì jìng	至	
致力于	zhìlìyú	至	
致命	zhì mìng	至	
致使	zhì shǐ	至	
窒息	zhì xī	穴	
智商	zhì shāng	日	
滞后	zhì hòu	氵	
滞留	zhì liú	氵	
置	zhì	罒	
中国画	Zhōng guó huà	丨	
中立	zhōng lì	丨	
中途	zhōng tú	丨	
中型	zhōng xíng	丨	
中性	zhōng xìng	丨	
中旬	zhōng xún	丨	
中庸	Zhōng yōng	丨	
中止	zhōng zhǐ	丨	
忠诚	zhōng chéng	心	
忠实	zhōng shí	心	
忠于	zhōng yú	心	
忠贞	zhōng zhēn	心	
终结	zhōng jié	纟	
终究	zhōng jiū	纟	
终生	zhōng shēng	纟	
衷心	zhōng xīn	衣	
肿瘤	zhǒng liú	⺼	
种族	zhǒng zú	禾	
仲裁	zhòng cái	亻	
众人	zhòng rén	人	
众所周知	zhòng suǒ zhōu zhī	人	
众志成城	zhòng zhì chéng chéng	人	
重播	chóng bō	里	
重创	zhòng chuāng	里	
重叠	chóng dié	里	
重返	chóng fǎn	里	
重合	chóng hé	里	
重量级	zhòng liàng jí	里	
重任	zhòng rèn	里	
重伤	zhòng shāng	里	
重申	chóng shēn	里	
重现	chóng xiàn	里	
重心	zhòng xīn	里	
重型	zhòng xíng	里	
重中之重	zhòng zhōng zhī zhòng	里	
周边	zhōu biān	口	
周到	zhōu dào	口	
周密	zhōu mì	口	
周旋	zhōu xuán	口	
昼夜	zhòu yè	尸	
皱	zhòu	皮	
骤然	zhòu rán	马	
朱红	zhū hóng	木	
株	zhū	木	
诸多	zhū duō	讠	
诸如此类	zhū rú cǐ lèi	讠	
竹竿	zhú gān	竹	
逐年	zhú nián	辶	
主	zhǔ	丶	
主编	zhǔ biān	丶	
主妇	zhǔ fù	丶	
主力	zhǔ lì	丶	
主权	zhǔ quán	丶	
主人公	zhǔ rén gōng	丶	
主食	zhǔ shí	丶	
主题歌	zhǔ tí gē	丶	
主演	zhǔ yǎn	丶	
主页	zhǔ yè	丶	
主义	zhǔ yì	丶	
主宰	zhǔ zǎi	丶	
拄	zhǔ	扌	
嘱咐	zhǔ fù	口	
瞩目	zhǔ mù	目	
住处	zhù chù	亻	
住户	zhù hù	亻	
住宿	zhù sù	亻	
住址	zhù zhǐ	亻	
助威	zhù wēi	力	
注	zhù	氵	
注定	zhù dìng	氵	
注入	zhù rù	氵	
贮藏	zhù cáng	贝	
筑	Zhù	⺮	
铸造	zhù zào	钅	
拽	yè	扌	
专程	zhuān chéng	一	
专柜	zhuān guì	一	
专栏	zhuān lán	一	
专卖店	zhuān mài diàn	一	
专人	zhuān rén	一	
专长	zhuān cháng	一	
专著	zhuān zhù	一	
专职	zhuān zhí	一	
专制	zhuān zhì	一	
专注	zhuān zhù	一	
砖	zhuān	石	
转播	zhuǎn bō	车	
转达	zhuǎn dá	车	
转机	zhuǎn jī	车	
转交	zhuǎn jiāo	车	
转型	zhuǎn xíng	车	
转学	zhuǎn xué	车	
转眼	zhuǎn yǎn	车	
转悠	zhuàn you	车	
转载	zhuǎn zǎi	车	
转折	zhuǎn zhé	车	
转折点	zhuǎn zhé diǎn	车	
撰写	zhuàn xiě	扌	
庄稼	zhuāng jia	广	
庄严	zhuāng yán	广	
庄园	zhuāng yuán	广	
桩	zhuāng	木	
装扮	zhuāng bàn	衣	
壮	Zhuàng	士	
壮大	zhuàng dà	士	
壮胆	zhuàng dǎn	士	
壮丽	zhuàng lì	士	
壮实	zhuàng shi	士	
状元	zhuàng yuán	犬	
撞击	zhuàng jī	扌	
追悼会	zhuī dào huì	辶	
追赶	zhuī gǎn	辶	
追溯	zhuī sù	辶	
追随	zhuī suí	辶	
追尾	zhuī wěi	辶	
追问	zhuī wèn	辶	
追逐	zhuī zhú	辶	
追踪	zhuī zōng	辶	
坠	zhuì	土	
准许	zhǔn xǔ	冫	
准则	zhǔn zé	冫	
卓越	zhuó yuè	十	
拙劣	zhuō liè	扌	
捉迷藏	zhuō mí cáng	扌	
灼热	zhuó rè	火	
酌情	zhuó qíng	酉	
兹	zī	艹	
姿势	zī shì	女	
姿态	zī tài	女	
资本主义	zī běn zhǔ yì	贝	
资历	zī lì	贝	
资深	zī shēn	贝	
资讯	zī xùn	贝	
滋润	zī rùn	氵	
滋味	zī wèi	氵	
字迹	zì jì	子	
字幕	zì mù	子	
字体	zì tǐ	子	
字眼	zì yǎn	子	
自卑	zì bēi	自	
自称	zì chēng	自	
自发	zì fā	自	
自费	zì fèi	自	
自负	zì fù	自	
自理	zì lǐ	自	
自力更生	zì lì gēng shēng	自	
自立	zì lì	自	
自强不息	zì qiáng bù xī	自	
自然而然	zì rán ér rán	自	
自然界	zì rán jiè	自	
自如	zì rú	自	
自始至终	zì shǐ zhì zhōng	自	
自私	zì sī	自	
自私自利	zì sī zì lì	自	
自卫	zì wèi	自	
自相矛盾	zì xiāng máo dùn	自	
自信心	zì xìn xīn	自	
自行	zì xíng	自	
自以为是	zì yǐ wéi shì	自	
自由自在	zì yóu zì zài	自	
自责	zì zé	自	
自助	zì zhù	自	
自尊	zì zūn	自	
自尊心	zì zūn xīn	自	
子弟	zǐ dì	子	
子孙	zǐ sūn	子	
宗	Zōng	宀	
宗旨	zōng zhǐ	宀	
综上所述	zōng shàng suǒ shù	纟	
总的来说	zǒng de lái shuō	心	
总额	zǒng é	心	
总而言之	zǒng ér yán zhī	心	
总计	zǒng jì	心	
纵观	zòng guān	纟	
纵横交错	zòng héng jiāo cuò	纟	
纵然	zòng rán	纟	
纵容	zòng róng	纟	
纵深	zòng shēn	纟	
粽子	zòng zi	米	
走过场	zǒu guò chǎng	走	
走后门	zǒu hòu mén	走	
走近	zǒu jìn	走	
走廊	zǒu láng	走	
走投无路	zǒu tóu wú lù	走	
走弯路	zǒu wān lù	走	
奏效	zòu xiào	大	
揍	zòu	扌	
租赁	zū lìn	禾	
足迹	zú jì	足	
足智多谋	zú zhì duō móu	足	
阻挡	zǔ dǎng	阝	
阻拦	zǔ lán	阝	
阻力	zǔ lì	阝	
阻挠	zǔ náo	阝	
组建	zǔ jiàn	纟	
组装	zǔ zhuāng	纟	
祖传	zǔ chuán	礻	
祖籍	zǔ jí	礻	
祖先	zǔ xiān	礻	
祖宗	zǔ zōng	礻	
钻空子	zuān kòng zi	钅	
钻石	zuàn shí	钅	
钻研	zuān yán	钅	
嘴唇	zuǐ chún	口	
罪犯	zuì fàn	罒	
罪魁祸首	zuì kuí huò shǒu	罒	
尊贵	zūn guì	寸	
尊严	zūn yán	寸	
遵循	zūn xún	辶	
遵照	zūn zhào	辶	
琢磨	zhuó mó	王	
左顾右盼	zuǒ gù yòu pàn	工	
佐料	zuǒ liào	亻	
作弊	zuò bì	亻	
作对	zuò duì	亻	
作风	zuò fēng	亻	
作客	zuò kè	亻	
作物	zuò wù	亻	
坐落	zuò luò	土	
座谈	zuò tán	广	
座右铭	zuò yòu míng	广	
做生意	zuò shēng yì	亻	
做证	zuò zhèng	亻	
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
