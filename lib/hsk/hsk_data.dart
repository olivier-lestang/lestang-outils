/* The vocabulary of the HSK levels 1 to 6, the official word lists of
   the Chinese proficiency test ( Hanyu Shuiping Kaoshi, programme 2.0
   of 2012 ): one constant per level, one word per line, the simplified
   hanzi, a tab, the pinyin reading, a tab, then the radical of the
   first character of the word.
   The electronic edition comes from the complete-hsk-vocabulary
   repository of drkameleon ( licence MIT ), which compiles the official
   lists; the lists of words themselves are facts.
   SPDX-License-Identifier: MIT. */

/* one class per word: the hanzi, its pinyin, its radical */
class HskWord {
  final String hanzi;
  final String pinyin;
  final String radical;
  const HskWord(this.hanzi, this.pinyin, this.radical);
}

const hsk1Str = '''
爱	ài	爫
八	bā	八
爸爸	bà ba	父
杯子	bēi zi	木
北京	Běi jīng	匕
本	běn	木
不	bù	一
不客气	bù kè qi	一
菜	cài	艹
茶	chá	艹
吃	chī	口
出租车	chū zū chē	凵
打电话	dǎ diàn huà	扌
大	dà	大
的	de	白
点	diǎn	灬
电脑	diàn nǎo	曰
电视	diàn shì	曰
电影	diàn yǐng	曰
东西	dōng xī	一
都	Dū	阝
读	dòu	讠
对不起	duì bu qǐ	寸
多	duō	夕
多少	duō shǎo	夕
儿子	ér zi	儿
二	èr	二
饭馆	fàn guǎn	饣
飞机	fēi jī	飞
分钟	fēn zhōng	刀
高兴	gāo xìng	高
个	gě	丨
工作	gōng zuò	工
狗	gǒu	犭
汉语	Hàn yǔ	氵
好	hǎo	女
喝	hē	口
和	Hé	口
很	hěn	彳
后面	hòu mian	口
回	huí	囗
会	huì	人
火车站	huǒ chē zhàn	火
几	jī	几
家	jiā	宀
叫	jiào	口
今天	jīn tiān	人
九	jiǔ	乙
开	kāi	廾
看	kān	目
看见	kàn jiàn	目
块	kuài	土
来	lái	木
老师	lǎo shī	老
了	le	亅
冷	Lěng	冫
里	Lǐ	里
零	líng	雨
六	liù	八
妈妈	mā ma	女
吗	má	口
买	mǎi	大
猫	māo	犭
没	méi	氵
没关系	méi guān xi	氵
米饭	mǐ fàn	米
名字	míng zi	口
明天	míng tiān	日
哪	nǎ	口
那	Nā	阝
呢	ne	口
能	Néng	⺼
你	nǐ	亻
年	Nián	干
女儿	nǚ ér	女
朋友	péng you	月
漂亮	piào liang	氵
苹果	píng guǒ	艹
七	qī	一
前面	qián miàn	刂
钱	Qián	钅
请	qǐng	讠
去	qù	厶
热	rè	灬
人	rén	人
认识	rèn shi	讠
日	Rì	日
三	Sān	一
商店	shāng diàn	口
上	shǎng	一
上午	shàng wǔ	一
少	shǎo	小
什么	shén me	亻
十	shí	十
时候	shí hou	日
是	shì	日
书	Shū	丨
谁	shéi	讠
水	Shuǐ	水
水果	shuǐ guǒ	水
睡觉	shuì jiào	目
说话	shuō huà	讠
四	sì	囗
岁	suì	山
他	tā	亻
她	tā	女
太	tài	大
天气	tiān qì	大
听	yǐn	口
同学	tóng xué	口
喂	wéi	口
我	wǒ	戈
我们	wǒ men	戈
五	wǔ	二
喜欢	xǐ huan	口
下	xià	一
下午	xià wǔ	一
下雨	xià yǔ	一
先生	xiān sheng	儿
现在	xiàn zài	王
想	xiǎng	心
小	xiǎo	小
小姐	xiǎo jie	小
些	xiē	二
写	xiě	冖
谢谢	xiè xie	讠
星期	xīng qī	日
学生	xué sheng	子
学习	xué xí	子
学校	xué xiào	子
一	yī	一
衣服	yī fu	衣
医生	yī shēng	匸
医院	yī yuàn	匸
椅子	yǐ zi	木
有	yǒu	月
月	yuè	月
再见	zài jiàn	冂
在	zài	土
怎么	zěn me	心
怎么样	zěn me yàng	心
这	zhè	辶
中国	Zhōng guó	丨
中午	zhōng wǔ	丨
住	zhù	亻
桌子	zhuō zi	木
字	zì	子
昨天	zuó tiān	日
坐	Zuò	土
做	zuò	亻
''';

const hsk2Str = '''
吧	bā	口
白	Bái	白
百	Bǎi	白
帮助	bāng zhù	巾
报纸	bào zhǐ	扌
比	Bǐ	比
便宜	biàn yí	亻
别	Bié	刂
唱歌	chàng gē	口
出	chū	凵
穿	chuān	穴
船	chuán	舟
次	cì	欠
从	cóng	人
错	Cuò	钅
打篮球	dǎ lán qiú	扌
大家	dà jiā	大
但是	dàn shì	亻
到	dào	刂
得	dé	彳
弟弟	dì di	弓
第一	dì yī	⺮
懂	dǒng	忄
房间	fáng jiān	户
非常	fēi cháng	非
服务员	fú wù yuán	月
高	Gāo	高
告诉	gào sù	口
哥哥	gē ge	口
给	gěi	纟
公共汽车	gōng gòng qì chē	八
公斤	gōng jīn	八
公司	gōng sī	八
贵	guì	贝
还	Huán	辶
孩子	hái zi	子
好吃	hǎo chī	女
号	háo	口
黑	Hēi	黑
红	Hóng	纟
欢迎	huān yíng	欠
回答	huí dá	囗
机场	jī chǎng	木
鸡蛋	jī dàn	鸟
件	jiàn	亻
教室	jiào shì	攵
介绍	jiè shào	人
姐姐	jiě jie	女
近	jìn	辶
进	jìn	辶
就	jiù	尢
觉得	jué de	见
咖啡	kā fēi	口
开始	kāi shǐ	廾
考试	kǎo shì	耂
可能	kě néng	口
可以	kě yǐ	口
课	kè	讠
快	kuài	忄
快乐	kuài lè	忄
累	lěi	糸
离	chī	禸
两	liǎng	一
路	Lù	足
旅游	lǚ yóu	方
卖	mài	十
慢	màn	忄
忙	máng	忄
每	měi	母
妹妹	mèi mei	女
门	Mén	门
男人	nán rén	田
您	nín	心
牛奶	niú nǎi	牛
女人	nǚ rén	女
旁边	páng biān	方
跑步	pǎo bù	足
票	piào	示
妻子	qī zǐ	女
起床	qǐ chuáng	走
千	qiān	十
晴	qíng	日
去年	qù nián	厶
让	ràng	讠
上班	shàng bān	一
身体	shēn tǐ	身
生病	shēng bìng	生
生日	shēng rì	生
时间	shí jiān	日
事情	shì qing	亅
手表	shǒu biǎo	手
手机	shǒu jī	手
送	sòng	辶
所以	suǒ yǐ	户
它	tā	宀
踢	tī	足
题	Tí	页
跳舞	tiào wǔ	足
外	wài	夕
完	wán	宀
玩	wán	王
晚上	wǎn shang	日
为	wéi	丶
问	wèn	门
问题	wèn tí	门
希望	xī wàng	巾
洗	xǐ	氵
西瓜	xī guā	西
向	Xiàng	口
小时	xiǎo shí	小
笑	xiào	⺮
新	Xīn	斤
姓	xìng	女
休息	xiū xi	亻
雪	Xuě	雨
颜色	yán sè	页
眼睛	yǎn jing	目
羊肉	yáng ròu	羊
药	yào	艹
要	yāo	覀
也	Yě	乚
一起	yī qǐ	一
已经	yǐ jīng	己
意思	yì si	心
因为	yīn wèi	囗
阴	Yīn	阝
游泳	yóu yǒng	氵
右边	yòu bian	口
鱼	Yú	鱼
元	Yuán	儿
远	yuǎn	辶
运动	yùn dòng	辶
再	zài	冂
早上	zǎo shang	日
张	Zhāng	弓
长	cháng	长
丈夫	zhàng fu	一
找	zhǎo	扌
着	zhāo	目
真	zhēn	目
正在	zhèng zài	止
知道	zhī dào	矢
准备	zhǔn bèi	冫
自行车	zì xíng chē	自
走	zǒu	走
最	zuì	曰
左边	zuǒ bian	工
''';

const hsk3Str = '''
阿姨	ā yí	阝
啊	ā	口
矮	ǎi	矢
爱好	ài hào	爫
安静	ān jìng	宀
把	bǎ	扌
班	Bān	王
搬	bān	扌
办法	bàn fǎ	力
办公室	bàn gōng shì	力
半	bàn	十
帮忙	bāng máng	巾
包	Bāo	勹
饱	bǎo	饣
北方	běi fāng	匕
被	bèi	衤
鼻子	bí zi	鼻
比较	bǐ jiào	比
比赛	bǐ sài	比
必须	bì xū	心
变化	biàn huà	又
表示	biǎo shì	衣
表演	biǎo yǎn	衣
别人	bié ren	刂
宾馆	bīn guǎn	宀
冰箱	bīng xiāng	冫
才	cái	扌
菜单	cài dān	艹
参加	cān jiā	厶
草	cǎo	艹
层	céng	尸
差	chā	工
超市	chāo shì	走
衬衫	chèn shān	衤
成绩	chéng jì	戈
城市	chéng shì	土
迟到	chí dào	辶
出现	chū xiàn	凵
除了	chú le	阝
厨房	chú fáng	厂
春	Chūn	日
词语	cí yǔ	讠
聪明	cōng ming	耳
打扫	dǎ sǎo	扌
打算	dǎ suàn	扌
带	dài	巾
担心	dān xīn	扌
蛋糕	dàn gāo	虫
当然	dāng rán	⺌
地	de	土
地方	dì fāng	土
地铁	dì tiě	土
地图	dì tú	土
灯	dēng	火
低	dī	亻
电梯	diàn tī	曰
电子	diàn zǐ	曰
东	Dōng	一
冬	dōng	⺀
动物	dòng wù	力
短	duǎn	矢
段	Duàn	殳
锻炼	duàn liàn	钅
多么	duō me	夕
饿	è	饣
而且	ér qiě	而
耳朵	ěr duo	耳
发烧	fā shāo	又
发现	fā xiàn	又
方便	fāng biàn	方
放	fàng	攵
放心	fàng xīn	攵
分	fēn	刀
附近	fù jìn	阝
复习	fù xí	夊
敢	gǎn	攵
感冒	gǎn mào	心
干净	gān jìng	十
刚才	gāng cái	刂
根据	gēn jù	木
跟	gēn	足
更	gēng	曰
公园	gōng yuán	八
故事	gù shì	攵
刮	guā	刂
关	Guān	丷
关系	guān xi	丷
关心	guān xīn	丷
关于	guān yú	丷
国家	guó jiā	囗
果汁	guǒ zhī	木
过去	guò qù	辶
还是	hái shi	辶
害怕	hài pà	宀
河	hé	氵
黑板	hēi bǎn	黑
护照	hù zhào	扌
花	Huā	艹
花园	huā yuán	艹
画	huà	田
坏	huài	土
环境	huán jìng	王
换	huàn	扌
黄	Huáng	黄
会议	huì yì	人
或者	huò zhě	戈
机会	jī huì	木
极	jí	木
几乎	jī hū	几
记得	jì de	讠
季节	jì jié	子
检查	jiǎn chá	木
简单	jiǎn dān	⺮
见面	jiàn miàn	见
健康	jiàn kāng	亻
讲	jiǎng	讠
角	Jué	角
脚	jiǎo	⺼
教	Jiào	攵
接	jiē	扌
街道	jiē dào	行
节目	jié mù	艹
节日	jié rì	艹
结婚	jié hūn	纟
结束	jié shù	纟
解决	jiě jué	角
借	jiè	亻
经常	jīng cháng	纟
经过	jīng guò	纟
经理	jīng lǐ	纟
久	jiǔ	丿
旧	jiù	日
举行	jǔ xíng	丶
句子	jù zi	口
决定	jué dìng	冫
可爱	kě ài	口
渴	kě	氵
刻	kè	刂
客人	kè rén	宀
空调	kōng tiáo	穴
口	kǒu	口
哭	kū	口
裤子	kù zi	衤
筷子	kuài zi	⺮
蓝	Lán	艹
老	lǎo	老
了解	liǎo jiě	亅
离开	lí kāi	禸
礼物	lǐ wù	礻
历史	lì shǐ	厂
脸	liǎn	⺼
练习	liàn xí	纟
辆	liàng	车
邻居	lín jū	阝
楼	Lóu	木
绿	lǜ	纟
马	Mǎ	马
马上	mǎ shàng	马
满意	mǎn yì	氵
帽子	mào zi	巾
米	Mǐ	米
面包	miàn bāo	面
面条	miàn tiáo	面
明白	míng bai	日
拿	ná	手
奶奶	nǎi nai	女
南	Nán	十
难	nán	又
难过	nán guò	又
年级	nián jí	干
年轻	nián qīng	干
鸟	diǎo	鸟
努力	nǔ lì	力
爬山	pá shān	爪
盘子	pán zi	皿
胖	pán	⺼
啤酒	pí jiǔ	口
葡萄	pú tao	艹
普通话	pǔ tōng huà	日
其实	qí shí	八
其他	qí tā	八
奇怪	qí guài	大
骑	jì	马
铅笔	qiān bǐ	钅
清楚	qīng chu	氵
秋	Qiū	禾
裙子	qún zi	衤
然后	rán hòu	灬
热情	rè qíng	灬
认为	rèn wéi	讠
认真	rèn zhēn	讠
容易	róng yì	宀
如果	rú guǒ	女
伞	sǎn	人
上网	shàng wǎng	一
生气	shēng qì	生
声音	shēng yīn	士
使	shǐ	亻
世界	shì jiè	一
瘦	shòu	疒
叔叔	shū shu	又
舒服	shū fu	舌
树	shù	木
数学	shù xué	攵
刷	shuā	刂
双	Shuāng	又
水平	shuǐ píng	水
司机	sī jī	口
虽然	suī rán	虫
太阳	tài yang	大
糖	táng	米
特别	tè bié	牛
疼	téng	疒
提高	tí gāo	扌
体育	tǐ yù	亻
甜	tián	甘
条	tiáo	木
同事	tóng shì	口
同意	tóng yì	口
头发	tóu fa	大
突然	tū rán	穴
图书馆	tú shū guǎn	囗
腿	tuǐ	⺼
完成	wán chéng	宀
碗	wǎn	石
万	mò	一
忘记	wàng jì	心
为了	wèi le	丶
为什么	wèi shén me	丶
位	wèi	亻
文化	wén huà	文
习惯	xí guàn	冫
洗手间	xǐ shǒu jiān	氵
洗澡	xǐ zǎo	氵
西	Xī	西
夏	Xià	夊
先	xiān	儿
相同	xiāng tóng	目
相信	xiāng xìn	目
香蕉	xiāng jiāo	香
像	xiàng	亻
小心	xiǎo xīn	小
校长	xiào zhǎng	木
鞋	xié	革
新闻	xīn wén	斤
新鲜	xīn xiān	斤
信	xìn	亻
行李箱	xíng li xiāng	行
兴趣	xìng qù	八
熊猫	xióng māo	灬
需要	xū yào	雨
选择	xuǎn zé	辶
眼镜	yǎn jìng	目
要求	yāo qiú	覀
爷爷	yé ye	父
一般	yī bān	一
一边	yī biān	一
一定	yī dìng	一
一共	yī gòng	一
一会儿	yī huì r	一
一样	yī yàng	一
一直	yī zhí	一
以后	yǐ hòu	人
以前	yǐ qián	人
以为	yǐ wéi	人
音乐	yīn yuè	音
银行	yín háng	钅
应该	yīng gāi	广
影响	yǐng xiǎng	彡
用	yòng	用
游戏	yóu xì	氵
有名	yǒu míng	月
又	yòu	又
遇到	yù dào	辶
愿意	yuàn yì	心
月亮	yuè liang	月
越	Yuè	走
云	yún	二
站	zhàn	立
照顾	zhào gu	灬
照片	zhào piàn	灬
照相机	zhào xiàng jī	灬
着急	zháo jí	目
只	zhǐ	口
中间	zhōng jiān	丨
终于	zhōng yú	纟
种	zhǒng	禾
重要	zhòng yào	里
周末	zhōu mò	口
主要	zhǔ yào	丶
注意	zhù yì	氵
祝	Zhù	礻
字典	zì diǎn	子
自己	zì jǐ	自
总是	zǒng shì	心
最近	zuì jìn	曰
作业	zuò yè	亻
作用	zuò yòng	亻
''';

const hsk4Str = '''
爱情	ài qíng	爫
安排	ān pái	宀
安全	ān quán	宀
按时	àn shí	扌
按照	àn zhào	扌
暗	àn	日
包括	bāo kuò	勹
保护	bǎo hù	亻
保证	bǎo zhèng	亻
报道	bào dào	扌
报名	bào míng	扌
抱	bào	扌
抱歉	bào qiàn	扌
倍	bèi	亻
本来	běn lái	木
笨	bèn	⺮
笔记本	bǐ jì běn	⺮
毕业	bì yè	比
遍	biàn	辶
标准	biāo zhǔn	木
表达	biǎo dá	衣
表格	biǎo gé	衣
表扬	biǎo yáng	衣
饼干	bǐng gān	饣
并且	bìng qiě	干
博士	bó shì	十
不但	bù dàn	一
不得不	bù dé bù	一
不管	bù guǎn	一
不过	bù guò	一
不仅	bù jǐn	一
部分	bù fen	阝
擦	cā	扌
猜	cāi	犭
材料	cái liào	木
参观	cān guān	厶
差不多	chà bu duō	工
尝	cháng	⺌
场	cháng	土
超过	chāo guò	走
吵	chǎo	口
成功	Chéng gōng	戈
成熟	chéng shú	戈
成为	chéng wéi	戈
诚实	chéng shí	讠
乘坐	chéng zuò	丿
吃惊	chī jīng	口
抽烟	chōu yān	扌
出差	chū chāi	凵
出发	chū fā	凵
出生	chū shēng	凵
传真	chuán zhēn	亻
窗户	chuāng hu	穴
词典	cí diǎn	讠
从来	cóng lái	人
粗心	cū xīn	米
答案	dá àn	⺮
打扮	dǎ ban	扌
打扰	dǎ rǎo	扌
打印	dǎ yìn	扌
打折	dǎ zhé	扌
打针	dǎ zhēn	扌
大夫	dà fū	大
大概	dà gài	大
大使馆	dà shǐ guǎn	大
大约	dà yuē	大
代表	dài biǎo	亻
代替	dài tì	亻
戴	Dài	戈
弹	dàn	弓
当	dāng	⺌
当地	dāng dì	⺌
当时	dāng shí	⺌
刀	Dāo	刀
导游	dǎo yóu	寸
到处	dào chù	刂
到底	dào dǐ	刂
道歉	dào qiàn	辶
地球	dì qiú	土
地址	dì zhǐ	土
得意	dé yì	彳
等	děng	⺮
底	de	广
调查	diào chá	讠
掉	diào	扌
丢	diū	一
动作	dòng zuò	力
堵车	dǔ chē	土
肚子	dù zi	⺼
断	duàn	斤
对	duì	寸
对话	duì huà	寸
对面	duì miàn	寸
顿	dùn	页
朵	duǒ	木
儿童	ér tóng	儿
而	ér	而
发	fā	又
发生	fā shēng	又
发展	fā zhǎn	又
法律	fǎ lǜ	氵
翻译	fān yì	羽
烦恼	fán nǎo	火
反对	fǎn duì	又
反映	fǎn yìng	又
范围	fàn wéi	艹
方法	fāng fǎ	方
方面	fāng miàn	方
方向	fāng xiàng	方
访问	fǎng wèn	讠
放弃	fàng qì	攵
放暑假	fàng shǔ jià	攵
分之	fēn zhī	刀
份	fèn	亻
丰富	fēng fù	丨
风景	fēng jǐng	风
否则	fǒu zé	口
符合	fú hé	⺮
父亲	fù qīn	父
负责	fù zé	贝
复印	fù yìn	夊
复杂	fù zá	夊
富	Fù	宀
改变	gǎi biàn	攵
感动	gǎn dòng	心
感觉	gǎn jué	心
感情	gǎn qíng	心
感谢	gǎn xiè	心
干	Gān	十
干杯	gān bēi	十
干燥	gān zào	十
刚刚	gāng gang	刂
高级	gāo jí	高
个子	gè zi	丨
各	gè	口
工具	gōng jù	工
工资	gōng zī	工
公里	gōng lǐ	八
共同	gòng tóng	八
购物	gòu wù	贝
够	gòu	夕
估计	gū jì	亻
孤单	gū dān	子
鼓励	gǔ lì	鼓
鼓掌	gǔ zhǎng	鼓
故意	gù yì	攵
顾客	gù kè	页
挂	guà	扌
关键	guān jiàn	丷
观众	guān zhòng	见
管理	guǎn lǐ	⺮
光	guāng	儿
广播	guǎng bō	广
广告	guǎng gào	广
逛	guàng	辶
规定	guī dìng	见
国际	guó jì	囗
果然	guǒ rán	木
过	Guō	辶
过程	guò chéng	辶
咳嗽	ké sou	口
海洋	hǎi yáng	氵
害羞	hài xiū	宀
寒假	hán jià	宀
汗	hán	氵
航班	háng bān	舟
好处	hǎo chǔ	女
好像	hǎo xiàng	女
号码	hào mǎ	口
合格	hé gé	口
合适	hé shì	口
盒子	hé zi	皿
猴子	hóu zi	犭
后悔	hòu huǐ	口
后来	hòu lái	口
厚	hòu	厂
忽然	hū rán	心
互相	hù xiāng	二
护士	hù shi	扌
怀疑	huái yí	忄
回忆	huí yì	囗
活动	huó dòng	氵
活泼	huó po	氵
火	Huǒ	火
获得	huò dé	艹
积极	jī jí	禾
积累	jī lěi	禾
基础	jī chǔ	土
激动	jī dòng	氵
及时	jí shí	又
即使	jí shǐ	卩
极其	jí qí	木
集合	jí hé	隹
计划	jì huà	讠
记者	jì zhě	讠
技术	jì shù	扌
既然	jì rán	旡
继续	jì xù	纟
寄	jì	宀
加班	jiā bān	力
加油站	jiā yóu zhàn	力
家具	jiā jù	宀
假	gēi	亻
价格	jià gé	亻
坚持	jiān chí	土
减肥	jiǎn féi	冫
减少	jiǎn shǎo	冫
将来	jiāng lái	丬
奖金	jiǎng jīn	大
降低	jiàng dī	阝
交	jiāo	亠
交流	jiāo liú	亠
交通	jiāo tōng	亠
骄傲	jiāo ào	马
饺子	jiǎo zi	饣
教授	jiào shòu	攵
教育	jiào yù	攵
接受	jiē shòu	扌
节约	jié yuē	艹
结果	jiē guǒ	纟
解释	jiě shì	角
尽管	jǐn guǎn	尸
紧张	jǐn zhāng	糸
进行	jìn xíng	辶
禁止	jìn zhǐ	示
京剧	Jīng jù	亠
经济	jīng jì	纟
经历	jīng lì	纟
经验	jīng yàn	纟
精彩	jīng cǎi	米
精神	jīng shén	米
警察	jǐng chá	言
竞争	jìng zhēng	立
竟然	jìng rán	立
镜子	jìng zi	钅
究竟	jiū jìng	穴
举办	jǔ bàn	丶
拒绝	jù jué	扌
距离	jù lí	足
开玩笑	kāi wán xiào	廾
看法	kàn fǎ	目
考虑	kǎo lǜ	耂
科学	kē xué	禾
棵	kē	木
可怜	kě lián	口
可是	kě shì	口
可惜	kě xī	口
肯定	kěn dìng	⺼
空气	kōng qì	穴
恐怕	kǒng pà	心
苦	kǔ	艹
宽	Kuān	宀
困	kùn	囗
困难	kùn nan	囗
扩大	kuò dà	扌
垃圾桶	lā jī tǒng	土
拉	lā	扌
辣	là	辛
来不及	lái bu jí	木
来得及	lái de jí	木
懒	lǎn	忄
浪费	làng fèi	氵
浪漫	làng màn	氵
老虎	lǎo hǔ	老
冷静	lěng jìng	冫
礼貌	lǐ mào	礻
理发	lǐ fà	王
理解	lǐ jiě	王
理想	lǐ xiǎng	王
力气	lì qi	力
厉害	lì hai	厂
例如	lì rú	亻
俩	liǎ	亻
连	Lián	辶
联系	lián xì	耳
凉快	liáng kuai	冫
亮	liàng	亠
聊天	liáo tiān	耳
另外	lìng wài	口
流泪	liú lèi	氵
流利	liú lì	氵
流行	liú xíng	氵
留	liú	田
留学	liú xué	田
律师	lǜ shī	彳
乱	luàn	乚
麻烦	má fan	麻
马虎	mǎ hu	马
满	Mǎn	氵
毛巾	máo jīn	毛
美丽	měi lì	羊
梦	mèng	木
密码	mì mǎ	宀
免费	miǎn fèi	儿
民族	mín zú	民
母亲	mǔ qīn	母
目的	mù dì	目
耐心	nài xīn	而
难道	nán dào	又
难受	nán shòu	又
内	nèi	入
内容	nèi róng	入
能力	néng lì	⺼
年龄	nián líng	干
农村	nóng cūn	冖
弄	lòng	廾
暖和	nuǎn huo	日
偶尔	ǒu ěr	亻
排列	pái liè	扌
判断	pàn duàn	刂
陪	péi	阝
批评	pī píng	扌
皮肤	pí fū	皮
脾气	pí qi	⺼
篇	piān	⺮
骗	piàn	马
乒乓球	pīng pāng qiú	丿
平时	píng shí	广
瓶子	píng zi	瓦
破	pò	石
普遍	pǔ biàn	日
其次	qí cì	八
其中	qí zhōng	八
起飞	qǐ fēi	走
起来	qǐ lai	走
气候	qì hòu	气
千万	qiān wàn	十
签证	qiān zhèng	⺮
墙	qiáng	土
敲	qiāo	攴
桥	qiáo	木
巧克力	qiǎo kè lì	工
亲戚	qīn qi	立
轻	qīng	车
轻松	qīng sōng	车
情况	qíng kuàng	忄
请假	qǐng jià	讠
请客	qǐng kè	讠
穷	qióng	穴
区别	qū bié	匸
取	qǔ	又
全部	quán bù	入
缺点	quē diǎn	缶
缺少	quē shǎo	缶
却	què	卩
确实	què shí	石
群	qún	羊
然而	rán ér	灬
热闹	rè nao	灬
人民币	rén mín bì	人
任何	rèn hé	亻
任务	rèn wu	亻
扔	rēng	扌
仍然	réng rán	亻
日记	rì jì	日
入口	rù kǒu	入
软	ruǎn	车
散步	sàn bù	攵
森林	sēn lín	木
沙发	shā fā	氵
伤心	shāng xīn	亻
商量	shāng liang	口
稍微	shāo wēi	禾
社会	shè huì	礻
申请	shēn qǐng	田
深	shēn	氵
甚至	shèn zhì	甘
生活	shēng huó	生
生命	shēng mìng	生
省	shěng	目
剩	shèng	刂
失败	shī bài	大
失望	shī wàng	大
师傅	shī fu	巾
狮子	Shī zǐ	犭
湿润	shī rùn	氵
十分	shí fēn	十
实际	shí jì	宀
实在	shí zài	宀
食品	shí pǐn	食
使用	shǐ yòng	亻
世纪	shì jì	一
市场	shì chǎng	巾
试	shì	讠
适合	shì hé	辶
适应	shì yìng	辶
收	shōu	攵
收入	shōu rù	攵
收拾	shōu shi	攵
首都	shǒu dū	首
首先	shǒu xiān	首
受不了	shòu bù liǎo	又
受到	shòu dào	又
售货员	shòu huò yuán	口
输	shū	车
熟悉	shú xī	灬
数量	shù liàng	攵
数字	shù zì	攵
帅	Shuài	巾
顺便	shùn biàn	页
顺利	shùn lì	页
顺序	shùn xù	页
说明	shuō míng	讠
硕士	shuò shì	石
死	sǐ	歹
速度	sù dù	辶
塑料袋	sù liào dài	土
酸	suān	酉
算	suàn	⺮
随便	suí biàn	阝
随着	suí zhe	阝
孙子	Sūn zǐ	子
所有	suǒ yǒu	户
台	Tái	口
抬	tái	扌
态度	tài du	心
谈	Tán	讠
汤	Tāng	氵
躺	tǎng	身
趟	tāng	走
讨论	tǎo lùn	讠
讨厌	tǎo yàn	讠
特点	tè diǎn	牛
提供	tí gōng	扌
提前	tí qián	扌
提醒	tí xǐng	扌
填空	tián kòng	土
条件	tiáo jiàn	木
停止	tíng zhǐ	亻
挺	tǐng	扌
通过	tōng guò	辶
通知	tōng zhī	辶
同情	tóng qíng	口
推	tuī	扌
推迟	tuī chí	扌
脱	tuō	⺼
袜子	wà zi	衤
完全	wán quán	宀
网球	wǎng qiú	网
网站	wǎng zhàn	网
往	wǎng	彳
往往	wǎng wǎng	彳
危险	wēi xiǎn	㔾
味道	wèi dao	口
温度	wēn dù	氵
文章	wén zhāng	文
握手	wò shǒu	扌
污染	wū rǎn	氵
无	wú	无
无聊	wú liáo	无
无论	wú lùn	无
误会	wù huì	讠
吸引	xī yǐn	口
洗衣机	xǐ yī jī	氵
西红柿	xī hóng shì	西
咸	Xián	口
现代	Xiàn dài	王
限制	xiàn zhì	阝
羡慕	xiàn mù	羊
相反	xiāng fǎn	目
香	xiāng	香
详细	xiáng xì	讠
响	xiǎng	口
消息	xiāo xi	氵
小说	xiǎo shuō	小
效果	xiào guǒ	攵
笑话	xiào hua	⺮
心情	xīn qíng	心
辛苦	xīn kǔ	辛
信任	xìn rèn	亻
信心	xìn xīn	亻
信用卡	xìn yòng kǎ	亻
行	háng	行
醒	xǐng	酉
兴奋	xīng fèn	八
幸福	xìng fú	干
性别	xìng bié	忄
性格	xìng gé	忄
修	Xiū	亻
许多	xǔ duō	讠
血	xuè	血
压力	yā lì	厂
牙膏	yá gāo	牙
亚洲	Yà zhōu	一
呀	ya	口
严格	yán gé	一
严重	yán zhòng	一
研究生	yán jiū shēng	石
盐	yán	皿
演出	yǎn chū	氵
演员	yǎn yuán	氵
阳光	yáng guāng	阝
养成	yǎng chéng	丷
样子	yàng zi	木
邀请	yāo qǐng	辶
钥匙	yào shi	钅
也许	yě xǔ	乚
叶子	yè zi	口
页	xié	页
一切	yī qiè	一
以	Yǐ	人
亿	yì	亻
艺术	yì shù	艹
意见	yì jiàn	心
因此	yīn cǐ	囗
引起	yǐn qǐ	弓
饮料	yǐn liào	饣
印象	yìn xiàng	卩
赢	yíng	贝
硬	yìng	石
永远	yǒng yuǎn	水
勇敢	yǒng gǎn	力
优点	yōu diǎn	亻
优秀	yōu xiù	亻
幽默	yōu mò	幺
尤其	yóu qí	尢
由	yóu	田
由于	yóu yú	田
有趣	yǒu qù	月
友好	Yǒu hǎo	又
友谊	yǒu yì	又
于是	yú shì	二
愉快	yú kuài	忄
与	yú	一
羽毛球	yǔ máo qiú	羽
语法	yǔ fǎ	讠
语言	yǔ yán	讠
预习	yù xí	页
原来	yuán lái	厂
原谅	yuán liàng	厂
原因	yuán yīn	厂
圆	yuán	囗
约会	yuē huì	纟
阅读	yuè dú	门
允许	yǔn xǔ	儿
杂志	zá zhì	木
咱们	zán men	口
暂时	zàn shí	日
脏	zàng	⺼
责任	zé rèn	贝
增加	zēng jiā	土
增长	zēng zhǎng	土
窄	zhǎi	穴
长城	Cháng chéng	长
长江	Cháng Jiāng	长
招聘	zhāo pìn	扌
著名	zhù míng	艹
真正	zhēn zhèng	目
整理	zhěng lǐ	攵
整齐	zhěng qí	攵
正常	zhèng cháng	止
正好	zhèng hǎo	止
正确	zhèng què	止
正式	zhèng shì	止
证明	zhèng míng	讠
之	zhī	丿
支持	zhī chí	支
知识	zhī shi	矢
直接	zhí jiē	目
值得	zhí de	亻
职业	zhí yè	耳
植物	zhí wù	木
只好	zhǐ hǎo	口
只要	zhǐ yào	口
指	zhǐ	扌
至少	zhì shǎo	至
制造	zhì zào	刂
质量	zhì liàng	厂
中文	Zhōng wén	丨
重点	chóng diǎn	里
重视	zhòng shì	里
重新	chóng xīn	里
周围	zhōu wéi	口
猪	zhū	犭
逐渐	zhú jiàn	辶
主动	zhǔ dòng	丶
主意	zhǔ yi	丶
祝贺	zhù hè	礻
专门	zhuān mén	一
专业	zhuān yè	一
赚	zhuàn	贝
撞	zhuàng	扌
准确	zhǔn què	冫
准时	zhǔn shí	冫
仔细	zǐ xì	亻
自然	zì rán	自
总结	zǒng jié	心
租	zū	禾
组成	zǔ chéng	纟
组织	zǔ zhī	纟
嘴	zuǐ	口
最好	zuì hǎo	曰
最后	zuì hòu	曰
尊重	zūn zhòng	寸
作者	zuò zhě	亻
座	zuò	广
座位	zuò wèi	广
做生意	zuò shēng yì	亻
''';

const hsk5Str = '''
唉	āi	口
爱护	ài hù	爫
爱惜	ài xī	爫
爱心	ài xīn	爫
安慰	ān wèi	宀
安装	ān zhuāng	宀
岸	àn	山
把握	bǎ wò	扌
摆	bǎi	扌
班主任	bān zhǔ rèn	王
办理	bàn lǐ	力
傍晚	bàng wǎn	亻
棒	bàng	木
包裹	bāo guǒ	勹
包含	bāo hán	勹
包子	bāo zi	勹
薄	Bó	艹
宝贝	bǎo bèi	宀
宝贵	bǎo guì	宀
保持	bǎo chí	亻
保存	bǎo cún	亻
保留	bǎo liú	亻
保险	bǎo xiǎn	亻
报告	bào gào	扌
悲观	bēi guān	心
背	bēi	⺼
背景	bèi jǐng	⺼
被子	bèi zi	衤
本科	běn kē	木
本领	běn lǐng	木
本质	běn zhì	木
比例	bǐ lì	比
比如	bǐ rú	比
彼此	bǐ cǐ	彳
必然	bì rán	心
必需	bì xū	心
必要	bì yào	心
毕竟	bì jìng	比
避免	bì miǎn	辶
编辑	biān jí	纟
鞭炮	biān pào	革
便	biàn	亻
辩论	biàn lùn	辛
标点	biāo diǎn	木
标志	biāo zhì	木
表面	biǎo miàn	衣
表明	biǎo míng	衣
表情	biǎo qíng	衣
表现	biǎo xiàn	衣
丙	bǐng	一
病毒	bìng dú	疒
玻璃	bō li	王
脖子	bó zi	⺼
博物馆	bó wù guǎn	十
补充	bǔ chōng	衤
不安	bù ān	一
不必	bù bì	一
不得了	bù dé liǎo	一
不断	bù duàn	一
不好意思	bù hǎo yì si	一
不见得	bù jiàn de	一
不免	bù miǎn	一
不耐烦	bù nài fán	一
不然	bù rán	一
不如	bù rú	一
不要紧	bù yào jǐn	一
不足	bù zú	一
布	bù	巾
步骤	bù zhòu	止
部门	bù mén	阝
财产	cái chǎn	贝
采访	cǎi fǎng	釆
采取	cǎi qǔ	釆
彩虹	cǎi hóng	彡
踩	cǎi	足
参考	cān kǎo	厶
参与	cān yù	厶
餐厅	cān tīng	食
残疾	cán jí	歹
惭愧	cán kuì	忄
操场	cāo chǎng	扌
操心	cāo xīn	扌
册	cè	冂
厕所	cè suǒ	厂
测验	cè yàn	氵
曾经	céng jīng	曰
叉子	chā zi	又
插	chā	扌
差别	chā bié	工
拆	chāi	扌
产品	chǎn pǐn	亠
产生	chǎn shēng	亠
常识	cháng shí	巾
抄	chāo	扌
朝	Cháo	月
朝代	cháo dài	月
吵架	chǎo jià	口
炒	chǎo	火
车库	chē kù	车
车厢	chē xiāng	车
彻底	chè dǐ	彳
沉默	chén mò	氵
趁	chèn	走
称呼	chēng hu	禾
称赞	chēng zàn	禾
成分	chéng fèn	戈
成果	chéng guǒ	戈
成就	chéng jiù	戈
成立	chéng lì	戈
成语	chéng yǔ	戈
成长	chéng zhǎng	戈
承担	chéng dān	手
承认	chéng rèn	手
承受	chéng shòu	手
诚恳	chéng kěn	讠
乘	Chéng	丿
程度	chéng dù	禾
程序	chéng xù	禾
吃亏	chī kuī	口
池子	chí zi	氵
持续	chí xù	扌
尺子	chǐ zi	尸
翅膀	chì bǎng	羽
充电器	chōng diàn qì	儿
充分	chōng fèn	儿
充满	chōng mǎn	儿
冲	chōng	冫
宠物	chǒng wù	宀
抽屉	chōu ti	扌
抽象	chōu xiàng	扌
丑	Chǒu	一
臭	chòu	自
出版	chū bǎn	凵
出口	chū kǒu	凵
出色	chū sè	凵
出席	chū xí	凵
初级	chū jí	刀
除	chú	阝
除非	chú fēi	阝
除夕	Chú xī	阝
处理	chǔ lǐ	夂
传播	chuán bō	亻
传递	chuán dì	亻
传染	chuán rǎn	亻
传说	chuán shuō	亻
传统	chuán tǒng	亻
窗帘	chuāng lián	穴
闯	chuǎng	门
创造	chuàng zào	刂
吹	chuī	口
辞职	cí zhí	舌
磁带	cí dài	石
此外	cǐ wài	止
次要	cì yào	欠
刺激	cì jī	刂
匆忙	cōng máng	勹
从此	cóng cǐ	人
从而	cóng ér	人
从前	cóng qián	人
从事	cóng shì	人
促进	cù jìn	亻
促使	cù shǐ	亻
醋	cù	酉
催	cuī	亻
存	cún	子
存在	cún zài	子
措施	cuò shī	扌
错误	cuò wù	钅
达到	dá dào	辶
答应	dā ying	⺮
打工	dǎ gōng	扌
打交道	dǎ jiāo dào	扌
打喷嚏	dǎ pēn tì	扌
打听	dǎ ting	扌
打招呼	dǎ zhāo hu	扌
大方	dà fāng	大
大象	dà xiàng	大
大型	dà xíng	大
呆	dāi	口
待遇	dài yù	彳
贷款	dài kuǎn	贝
单纯	dān chún	丷
单调	dān diào	丷
单独	dān dú	丷
单位	dān wèi	丷
单元	dān yuán	丷
担任	dān rèn	扌
耽误	dān wu	耳
胆小鬼	dǎn xiǎo guǐ	⺼
淡	dàn	氵
当代	dāng dài	⺌
挡	dǎng	扌
导演	dǎo yǎn	寸
导致	dǎo zhì	寸
岛	dǎo	山
到达	dào dá	刂
倒	dǎo	亻
倒霉	dǎo méi	亻
道德	dào dé	辶
道理	dào li	辶
地道	dì dào	土
地理	dì lǐ	土
地区	dì qū	土
地毯	dì tǎn	土
地位	dì wèi	土
地震	dì zhèn	土
的确	dí què	白
登机牌	dēng jī pái	癶
登记	dēng jì	癶
等待	děng dài	⺮
等候	děng hòu	⺮
等于	děng yú	⺮
滴	dī	氵
敌人	dí rén	舌
递	dì	辶
点头	diǎn tóu	灬
点心	diǎn xin	灬
电池	diàn chí	曰
电台	diàn tái	曰
钓	diào	钅
调皮	tiáo pí	讠
调整	tiáo zhěng	讠
丁	Dīng	一
顶	dǐng	页
动画片	dòng huà piàn	力
冻	dòng	冫
洞	dòng	氵
豆腐	dòu fu	豆
逗	dòu	辶
独立	dú lì	犭
独特	dú tè	犭
度过	dù guò	广
短信	duǎn xìn	矢
堆	duī	土
对比	duì bǐ	寸
对待	duì dài	寸
对方	duì fāng	寸
对手	duì shǒu	寸
对象	duì xiàng	寸
对于	duì yú	寸
吨	dūn	口
蹲	dūn	足
多亏	duō kuī	夕
多余	duō yú	夕
躲藏	duǒ cáng	身
恶劣	è liè	心
发表	fā biǎo	又
发愁	fā chóu	又
发达	fā dá	又
发抖	fā dǒu	又
发挥	fā huī	又
发明	fā míng	又
发票	fā piào	又
发言	fā yán	又
罚款	fá kuǎn	罒
法院	fǎ yuàn	氵
翻	fān	羽
凡是	fán shì	几
繁荣	fán róng	糸
反而	fǎn ér	又
反复	fǎn fù	又
反应	fǎn yìng	又
反正	fǎn zhèng	又
方	Fāng	方
方案	fāng àn	方
方式	fāng shì	方
妨碍	fáng ài	女
房东	fáng dōng	户
仿佛	fǎng fú	亻
放松	fàng sōng	攵
非	Fēi	非
肥皂	féi zào	⺼
废话	fèi huà	广
肺	fèi	⺼
费用	fèi yòng	贝
分别	fēn bié	刀
分布	fēn bù	刀
分配	fēn pèi	刀
分析	fēn xī	刀
纷纷	fēn fēn	纟
奋斗	fèn dòu	大
愤怒	fèn nù	忄
风格	fēng gé	风
风俗	fēng sú	风
风险	fēng xiǎn	风
疯狂	fēng kuáng	疒
讽刺	fěng cì	讠
否定	fǒu dìng	口
否认	fǒu rèn	口
扶	fú	扌
服从	fú cóng	月
服装	fú zhuāng	月
幅	fú	巾
辅导	fǔ dǎo	车
付款	fù kuǎn	亻
妇女	fù nǚ	女
复制	fù zhì	夊
改革	gǎi gé	攵
改进	gǎi jìn	攵
改善	gǎi shàn	攵
改正	gǎi zhèng	攵
盖	Gě	皿
概括	gài kuò	木
概念	gài niàn	木
赶紧	gǎn jǐn	走
赶快	gǎn kuài	走
感激	gǎn jī	心
感受	gǎn shòu	心
感想	gǎn xiǎng	心
干脆	gān cuì	十
干活儿	gàn huó r	十
钢铁	gāng tiě	钅
高档	gāo dàng	高
高速	gāo sù	高
搞	gǎo	扌
告别	gào bié	口
胳膊	gē bo	⺼
鸽子	gē zi	鸟
革命	gé mìng	革
格外	gé wài	木
隔壁	gé bì	阝
个别	gè bié	丨
个人	gè rén	丨
个性	gè xìng	丨
各自	gè zì	口
根	gēn	木
根本	gēn běn	木
更加	gèng jiā	曰
工厂	gōng chǎng	工
工程师	gōng chéng shī	工
工人	gōng rén	工
工业	gōng yè	工
公布	gōng bù	八
公开	gōng kāi	八
公平	gōng píng	八
公寓	gōng yù	八
公元	gōng yuán	八
公主	gōng zhǔ	八
功夫	gōng fu	力
功能	gōng néng	力
贡献	gòng xiàn	贝
沟通	gōu tōng	氵
构成	gòu chéng	木
姑姑	gū gu	女
姑娘	gū niang	女
古代	gǔ dài	口
古典	gǔ diǎn	口
古老	gǔ lǎo	口
股票	gǔ piào	⺼
骨头	gǔ tou	骨
鼓舞	gǔ wǔ	鼓
固定	gù dìng	囗
固体	gù tǐ	囗
雇佣	gù yōng	隹
挂号	guà hào	扌
乖	guāi	丿
拐弯	guǎi wān	扌
怪不得	guài bu de	忄
关闭	guān bì	丷
关怀	guān huái	丷
观察	guān chá	见
观点	guān diǎn	见
观念	guān niàn	见
官	Guān	宀
冠军	guàn jūn	冖
管子	Guǎn zǐ	⺮
罐头	guàn tou	缶
光滑	guāng huá	儿
光临	guāng lín	儿
光明	guāng míng	儿
光盘	guāng pán	儿
光荣	guāng róng	儿
广场	guǎng chǎng	广
广大	guǎng dà	广
广泛	guǎng fàn	广
规矩	guī ju	见
规律	guī lǜ	见
规模	guī mó	见
规则	guī zé	见
柜台	guì tái	木
滚	gǔn	氵
锅	guō	钅
国籍	guó jí	囗
国庆节	Guó qìng jié	囗
果实	guǒ shí	木
过分	guò fèn	辶
过敏	guò mǐn	辶
过期	guò qī	辶
哈	Hā	口
海关	hǎi guān	氵
海鲜	hǎi xiān	氵
喊	hǎn	口
豪华	háo huá	豕
好奇	hào qí	女
合法	hé fǎ	口
合理	hé lǐ	口
合同	hé tong	口
合影	hé yǐng	口
合作	hé zuò	口
何必	hé bì	亻
何况	hé kuàng	亻
和平	Hé píng	口
核心	hé xīn	木
恨	hèn	忄
横	héng	木
后果	hòu guǒ	口
呼吸	hū xī	口
忽视	hū shì	心
胡说	hú shuō	⺼
胡同	hú tòng	⺼
胡须	hú xū	⺼
壶	hú	士
蝴蝶	hú dié	虫
糊涂	hú tu	米
花生	huā shēng	艹
华裔	Huá yì	十
滑冰	huá bīng	氵
化学	huà xué	匕
划船	huá chuán	刂
话题	huà tí	讠
怀念	huái niàn	忄
缓解	huǎn jiě	纟
幻想	huàn xiǎng	幺
慌张	huāng zhāng	忄
皇帝	huáng dì	白
皇后	huáng hòu	白
黄瓜	huáng guā	黄
黄金	huáng jīn	黄
灰	huī	火
灰尘	huī chén	火
灰心	huī xīn	火
恢复	huī fù	忄
挥	huī	扌
汇率	huì lǜ	氵
会计	kuài jì	人
婚礼	hūn lǐ	女
婚姻	hūn yīn	女
活跃	huó yuè	氵
火柴	huǒ chái	火
伙伴	huǒ bàn	亻
机器	jī qì	木
肌肉	jī ròu	⺼
基本	jī běn	土
激烈	jī liè	氵
及格	jí gé	又
急忙	jí máng	心
集体	jí tǐ	隹
集中	jí zhōng	隹
计算	jì suàn	讠
记录	jì lù	讠
记忆	jì yì	讠
纪录	jì lù	纟
纪律	jì lǜ	纟
纪念	jì niàn	纟
寂寞	jì mò	宀
夹子	jiā zi	一
家庭	jiā tíng	宀
家务	jiā wù	宀
家乡	jiā xiāng	宀
嘉宾	jiā bīn	口
甲	jiǎ	田
假如	jiǎ rú	亻
假装	jiǎ zhuāng	亻
价值	jià zhí	亻
驾驶	jià shǐ	马
嫁	jià	女
尖锐	jiān ruì	小
坚决	jiān jué	土
坚强	jiān qiáng	土
肩膀	jiān bǎng	⺼
艰巨	jiān jù	又
艰苦	jiān kǔ	又
煎	jiān	灬
捡	jiǎn	扌
剪刀	jiǎn dāo	刀
简历	jiǎn lì	⺮
简直	jiǎn zhí	⺮
建立	jiàn lì	廴
建设	jiàn shè	廴
建议	jiàn yì	廴
建筑	jiàn zhù	廴
健身房	jiàn shēn fáng	亻
键盘	jiàn pán	钅
讲究	jiǎng jiu	讠
讲座	jiǎng zuò	讠
降落	jiàng luò	阝
酱油	jiàng yóu	酉
交换	jiāo huàn	亠
交际	jiāo jì	亠
郊区	jiāo qū	阝
浇	jiāo	氵
胶水	jiāo shuǐ	⺼
角度	jiǎo dù	角
角色	jué sè	角
狡猾	jiǎo huá	犭
教材	jiào cái	攵
教练	jiào liàn	攵
教训	jiào xun	攵
阶段	jiē duàn	阝
接触	jiē chù	扌
接待	jiē dài	扌
接近	jiē jìn	扌
接着	jiē zhe	扌
节	jiē	艹
节省	jié shěng	艹
结构	jié gòu	纟
结合	jié hé	纟
结论	jié lùn	纟
结实	jiē shí	纟
结账	jié zhàng	纟
解放	jiě fàng	角
解说员	jiě shuō yuán	角
戒烟	jiè yān	戈
戒指	jiè zhi	戈
届	jiè	尸
借口	jiè kǒu	亻
金属	jīn shǔ	金
尽力	jìn lì	尸
尽量	jǐn liàng	尸
紧	jǐn	糸
紧急	jǐn jí	糸
谨慎	jǐn shèn	讠
近代	jìn dài	辶
进步	jìn bù	辶
进口	jìn kǒu	辶
经典	jīng diǎn	纟
经营	jīng yíng	纟
精力	jīng lì	米
景色	jǐng sè	日
敬爱	jìng ài	攵
酒吧	jiǔ bā	酉
救	jiù	攵
救护车	jiù hù chē	攵
舅舅	jiù jiu	臼
居然	jū rán	户
桔子	jú zi	木
举	jǔ	丶
巨大	jù dà	匚
具备	jù bèi	八
具体	jù tǐ	八
俱乐部	jù lè bù	亻
据说	jù shuō	扌
聚会	jù huì	耳
捐	juān	扌
卷	juǎn	㔾
决赛	jué sài	冫
决心	jué xīn	冫
绝对	jué duì	纟
军事	jūn shì	车
均匀	jūn yún	土
卡车	kǎ chē	卜
开发	kāi fā	廾
开放	kāi fàng	廾
开幕式	kāi mù shì	廾
开心	kāi xīn	廾
砍	kǎn	石
看不起	kàn bu qǐ	目
看来	kàn lai	目
抗议	kàng yì	扌
烤鸭	kǎo yā	火
颗	kē	页
可见	kě jiàn	口
可靠	kě kào	口
可怕	kě pà	口
克	Kè	儿
克服	kè fú	儿
刻苦	kè kǔ	刂
客观	kè guān	宀
客厅	kè tīng	宀
课程	kè chéng	讠
空间	kōng jiān	穴
空闲	kòng xián	穴
恐怖	kǒng bù	心
控制	kòng zhì	扌
口味	kǒu wèi	口
夸	kuā	大
矿泉水	kuàng quán shuǐ	石
蜡烛	là zhú	虫
辣椒	là jiāo	辛
来自	lái zì	木
拦	lán	扌
烂	làn	火
狼	láng	犭
劳动	láo dòng	力
劳驾	láo jià	力
老百姓	lǎo bǎi xìng	老
老板	lǎo bǎn	老
老实	lǎo shi	老
老鼠	lǎo shǔ	老
姥姥	lǎo lao	女
乐观	lè guān	丿
了不起	liǎo bu qǐ	亅
雷	Léi	雨
类	lèi	大
厘米	lí mǐ	厂
离婚	lí hūn	禸
梨	lí	木
礼拜天	Lǐ bài tiān	礻
理论	lǐ lùn	王
理由	lǐ yóu	王
力量	lì liang	力
立方	lì fāng	立
立即	lì jí	立
立刻	lì kè	立
利润	lì rùn	刂
利息	lì xī	刂
利益	lì yì	刂
利用	lì yòng	刂
粒	lì	米
连忙	lián máng	辶
连续剧	lián xù jù	辶
联合	lián hé	耳
恋爱	liàn ài	心
良好	liáng hǎo	艮
粮食	liáng shi	米
临时	lín shí	丨
灵活	líng huó	彐
铃	líng	钅
零件	líng jiàn	雨
零钱	líng qián	雨
零食	líng shí	雨
领导	lǐng dǎo	页
领域	lǐng yù	页
浏览	liú lǎn	氵
流传	liú chuán	氵
龙	Lóng	龙
漏	lòu	氵
陆地	lù dì	阝
陆续	lù xù	阝
录取	lù qǔ	彐
录音	lù yīn	彐
露	Lù	雨
轮流	lún liú	车
论文	lùn wén	讠
逻辑	luó ji	辶
落后	luò hòu	艹
骂	mà	口
麦克风	mài kè fēng	麦
馒头	mán tou	饣
满足	mǎn zú	氵
毛	Máo	毛
毛病	máo bìng	毛
矛盾	máo dùn	矛
冒险	mào xiǎn	冂
贸易	mào yì	贝
眉毛	méi mao	目
煤炭	méi tàn	火
美术	měi shù	羊
魅力	mèi lì	鬼
迷路	mí lù	辶
谜语	mí yǔ	讠
秘密	mì mì	禾
秘书	mì shū	禾
密切	mì qiè	宀
蜜蜂	mì fēng	虫
棉花	mián hua	木
面对	miàn duì	面
面积	miàn jī	面
面临	miàn lín	面
苗条	miáo tiao	艹
描写	miáo xiě	扌
秒	miǎo	禾
民主	mín zhǔ	民
名牌	míng pái	口
名片	míng piàn	口
名胜	míng shèng	口
明确	míng què	日
明显	míng xiǎn	日
明信片	míng xìn piàn	日
明星	míng xīng	日
命令	mìng lìng	口
命运	mìng yùn	口
摸	mō	扌
模仿	mó fǎng	木
模糊	mó hu	木
摩托车	mó tuō chē	手
陌生	mò shēng	阝
某	mǒu	木
木头	mù tou	木
目标	mù biāo	目
目录	mù lù	目
目前	mù qián	目
哪怕	nǎ pà	口
难怪	nán guài	又
难看	nán kàn	又
脑袋	nǎo dai	⺼
内科	nèi kē	入
嫩	nèn	女
能干	néng gàn	⺼
能源	néng yuán	⺼
年代	nián dài	干
年纪	nián jì	干
念	niàn	心
宁可	nìng kě	宀
牛仔裤	niú zǎi kù	牛
农民	nóng mín	冖
农业	nóng yè	冖
浓	nóng	氵
女士	nǚ shì	女
偶然	ǒu rán	亻
拍	pāi	扌
排队	pái duì	扌
排球	pái qiú	扌
派	pài	氵
盼望	pàn wàng	目
培养	péi yǎng	土
赔偿	péi cháng	贝
佩服	pèi fú	亻
配合	pèi hé	酉
盆	pén	皿
碰见	pèng jiàn	石
批	pī	扌
批准	pī zhǔn	扌
披	pī	扌
皮鞋	pí xié	皮
疲劳	pí láo	疒
匹	pī	匸
片	piān	片
片面	piàn miàn	片
飘	piāo	风
频道	pín dào	页
品种	pǐn zhǒng	口
平	Píng	广
平常	píng cháng	广
平等	píng děng	广
平方	píng fāng	广
平衡	píng héng	广
平静	píng jìng	广
平均	píng jūn	广
评价	píng jià	讠
凭	píng	几
迫切	pò qiè	辶
破产	pò chǎn	石
破坏	pò huài	石
朴素	pǔ sù	木
期待	qī dài	月
期间	qī jiān	月
其余	qí yú	八
奇迹	qí jì	大
企图	qǐ tú	人
企业	qǐ yè	人
启发	qǐ fā	口
气氛	qì fēn	气
汽油	qì yóu	氵
牵	qiān	大
谦虚	qiān xū	讠
签字	qiān zì	⺮
前途	qián tú	刂
浅	jiān	氵
欠	qiàn	欠
枪	Qiāng	木
强调	qiáng diào	弓
强烈	qiáng liè	弓
抢	qiāng	扌
悄悄	qiāo qiāo	忄
瞧	qiáo	目
巧妙	qiǎo miào	工
切	qiē	刀
亲爱	qīn ài	立
亲切	qīn qiè	立
亲自	qīn zì	立
侵略	qīn lu:è	亻
勤奋	qín fèn	力
勤劳	qín láo	力
青	Qīng	青
青春	qīng chūn	青
青少年	qīng shào nián	青
轻视	qīng shì	车
清淡	qīng dàn	氵
情景	qíng jǐng	忄
情绪	qíng xù	忄
请求	qǐng qiú	讠
庆祝	qìng zhù	广
球迷	qiú mí	王
趋势	qū shì	走
取消	qǔ xiāo	又
娶	qǔ	女
去世	qù shì	厶
圈	juān	囗
全面	quán miàn	入
权力	quán lì	木
权利	quán lì	木
劝	quàn	力
缺乏	quē fá	缶
确定	què dìng	石
确认	què rèn	石
燃烧	rán shāo	火
嚷	rǎng	口
绕	rào	纟
热爱	rè ài	灬
热烈	rè liè	灬
热心	rè xīn	灬
人才	rén cái	人
人口	rén kǒu	人
人类	rén lèi	人
人生	rén shēng	人
人事	rén shì	人
人物	rén wù	人
人员	rén yuán	人
忍不住	rěn bu zhù	心
日常	rì cháng	日
日程	rì chéng	日
日历	rì lì	日
日期	rì qī	日
日用品	rì yòng pǐn	日
荣幸	róng xìng	艹
荣誉	róng yù	艹
融化	róng huà	鬲
如何	rú hé	女
如今	rú jīn	女
软件	ruǎn jiàn	车
弱	ruò	弓
洒	sǎ	氵
嗓子	sǎng zi	口
杀	shā	木
沙漠	shā mò	氵
沙滩	shā tān	氵
傻	shǎ	亻
晒	shài	日
删除	shān chú	刂
闪电	shǎn diàn	门
扇子	shàn zi	户
善良	shàn liáng	口
善于	shàn yú	口
商品	shāng pǐn	口
商业	shāng yè	口
上当	shàng dàng	一
勺子	sháo zi	勹
舌头	shé tou	舌
蛇	shé	虫
舍不得	shě bu de	舌
设备	shè bèi	讠
设计	shè jì	讠
设施	shè shī	讠
射击	shè jī	寸
摄影	shè yǐng	扌
伸	shēn	亻
身材	shēn cái	身
身份	shēn fèn	身
深刻	shēn kè	氵
神话	shén huà	礻
神经	shén jīng	礻
神秘	shén mì	礻
升	shēng	十
生产	shēng chǎn	生
生动	shēng dòng	生
声调	shēng diào	士
绳子	shéng zi	纟
省略	shěng lu:è	目
胜利	shèng lì	⺼
失眠	shī mián	大
失去	shī qù	大
失业	shī yè	大
诗	Shī	讠
石头	shí tou	石
时代	Shí dài	日
时刻	shí kè	日
时髦	shí máo	日
时期	shí qī	日
时尚	shí shàng	日
实话	shí huà	宀
实践	shí jiàn	宀
实习	shí xí	宀
实现	shí xiàn	宀
实行	shí xíng	宀
实验	shí yàn	宀
实用	shí yòng	宀
食物	shí wù	食
使劲儿	shǐ jìn r	亻
始终	shǐ zhōng	女
士兵	shì bīng	士
似的	shì de	亻
似乎	sì hū	亻
事实	shì shí	亅
事物	shì wù	亅
事先	shì xiān	亅
试卷	shì juàn	讠
是否	shì fǒu	日
收获	shōu huò	攵
收据	shōu jù	攵
手工	shǒu gōng	手
手术	shǒu shù	手
手套	shǒu tào	手
手续	shǒu xù	手
手指	shǒu zhǐ	手
寿命	shòu mìng	寸
受伤	shòu shāng	又
书架	shū jià	丨
梳子	shū zi	木
舒适	shū shì	舌
输入	shū rù	车
蔬菜	shū cài	艹
熟练	shú liàn	灬
属于	shǔ yú	尸
鼠标	shǔ biāo	鼠
数据	shù jù	攵
数码	shù mǎ	攵
摔	shuāi	扌
甩	shuǎi	用
双方	shuāng fāng	又
税	shuì	禾
说不定	shuō bu dìng	讠
说服	shuō fú	讠
丝绸	sī chóu	一
丝毫	sī háo	一
私人	sī rén	禾
思考	sī kǎo	心
思想	sī xiǎng	心
撕	sī	扌
寺庙	sì miào	寸
宿舍	sù shè	宀
随时	suí shí	阝
碎	suì	石
损失	sǔn shī	扌
缩短	suō duǎn	纟
缩小	suō xiǎo	纟
所	suǒ	户
所谓	suǒ wèi	户
锁	suǒ	钅
塔	tǎ	土
台阶	tái jiē	口
太极拳	tài jí quán	大
太太	tài tai	大
谈判	tán pàn	讠
坦率	tǎn shuài	土
烫	tàng	火
逃	táo	辶
逃避	táo bì	辶
桃	táo	木
套	tào	大
特殊	tè shū	牛
特意	tè yì	牛
特征	tè zhēng	牛
疼爱	téng ài	疒
提	dī	扌
提倡	tí chàng	扌
提纲	tí gāng	扌
提问	tí wèn	扌
题目	tí mù	页
体会	tǐ huì	亻
体积	tǐ jī	亻
体贴	tǐ tiē	亻
体现	tǐ xiàn	亻
体验	tǐ yàn	亻
天空	tiān kōng	大
天真	tiān zhēn	大
田野	tián yě	田
挑战	tiǎo zhàn	扌
通常	tōng cháng	辶
通讯	tōng xùn	辶
同时	tóng shí	口
铜	tóng	钅
统一	tǒng yī	纟
统治	tǒng zhì	纟
痛苦	tòng kǔ	疒
痛快	tòng kuài	疒
投资	tóu zī	扌
透明	tòu míng	辶
突出	tū chū	穴
土地	tǔ dì	土
土豆	tǔ dòu	土
吐	tǔ	口
兔子	tù zi	儿
团	tuán	囗
推辞	tuī cí	扌
推广	tuī guǎng	扌
推荐	tuī jiàn	扌
退	tuì	辶
退步	tuì bù	辶
退休	tuì xiū	辶
歪	wāi	止
外交	wài jiāo	夕
弯	wān	弓
完美	wán měi	宀
完善	wán shàn	宀
完整	wán zhěng	宀
玩具	wán jù	王
万一	wàn yī	一
王子	wáng zǐ	王
往返	wǎng fǎn	彳
危害	wēi hài	㔾
威胁	wēi xié	女
微笑	wēi xiào	彳
围巾	wéi jīn	囗
围绕	wéi rào	囗
违反	wéi fǎn	辶
唯一	wéi yī	口
维护	wéi hù	纟
伟大	wěi dà	亻
尾巴	wěi ba	尸
委屈	wěi qu	女
委托	wěi tuō	女
卫生间	wèi shēng jiān	乛
未必	wèi bì	木
未来	wèi lái	木
位置	wèi zhi	亻
胃	wèi	⺼
温暖	wēn nuǎn	氵
温柔	wēn róu	氵
文件	wén jiàn	文
文具	wén jù	文
文明	wén míng	文
文学	wén xué	文
闻	Wén	门
吻	wěn	口
稳定	wěn dìng	禾
问候	wèn hòu	门
卧室	wò shì	臣
屋子	wū zi	尸
无奈	wú nài	无
无数	wú shù	无
武器	wǔ qì	止
武术	wǔ shù	止
物理	wù lǐ	牛
物质	wù zhì	牛
雾	wù	雨
吸收	xī shōu	口
戏剧	xì jù	戈
系	xì	糸
系领带	xì lǐng dài	糸
系统	xì tǒng	糸
细节	xì jié	纟
瞎	xiā	目
下载	xià zǎi	一
吓	hè	口
鲜艳	xiān yàn	鱼
显得	xiǎn de	日
显然	xiǎn rán	日
显示	xiǎn shì	日
县	xiàn	厶
现金	xiàn jīn	王
现实	xiàn shí	王
现象	xiàn xiàng	王
相处	xiāng chǔ	目
相当	xiāng dāng	目
相对	xiāng duì	目
相关	xiāng guān	目
相似	xiāng sì	目
享受	xiǎng shòu	亠
想念	xiǎng niàn	心
想象	xiǎng xiàng	心
项	Xiàng	页
项链	xiàng liàn	页
项目	xiàng mù	页
象棋	xiàng qí	豕
象征	xiàng zhēng	豕
橡皮	xiàng pí	木
消费	xiāo fèi	氵
消化	xiāo huà	氵
消灭	xiāo miè	氵
消失	xiāo shī	氵
销售	xiāo shòu	钅
小吃	xiǎo chī	小
小伙子	xiǎo huǒ zi	小
小麦	xiǎo mài	小
小气	xiǎo qì	小
小偷	xiǎo tōu	小
孝顺	xiào shùn	子
效率	xiào lǜ	攵
歇	xiē	欠
协调	xié tiáo	十
斜	xié	斗
心理	xīn lǐ	心
心脏	xīn zàng	心
欣赏	xīn shǎng	欠
信封	xìn fēng	亻
信号	xìn hào	亻
信息	xìn xī	亻
行动	xíng dòng	行
行人	xíng rén	行
行为	xíng wéi	行
行业	háng yè	行
形成	xíng chéng	彡
形容	xíng róng	彡
形式	xíng shì	彡
形势	xíng shì	彡
形象	xíng xiàng	彡
形状	xíng zhuàng	彡
幸亏	xìng kuī	干
幸运	xìng yùn	干
性质	xìng zhì	忄
兄弟	xiōng dì	儿
胸	xiōng	⺼
雄伟	xióng wěi	隹
休闲	xiū xián	亻
修改	xiū gǎi	亻
虚心	xū xīn	虍
叙述	xù shù	又
宣布	xuān bù	宀
宣传	xuān chuán	宀
选举	xuǎn jǔ	辶
学期	xué qī	子
学术	xué shù	子
学问	xué wèn	子
寻找	xún zhǎo	彐
询问	xún wèn	讠
迅速	xùn sù	辶
训练	xùn liàn	讠
延长	Yán cháng	廴
严肃	yán sù	一
宴会	yàn huì	宀
阳台	yáng tái	阝
痒	yǎng	疒
样式	yàng shì	木
腰	yāo	⺼
摇	Yáo	扌
咬	yǎo	口
要不	yào bù	覀
要是	yào shi	覀
业务	yè wù	一
业余	yè yú	一
夜	yè	夕
液体	yè tǐ	氵
一辈子	yī bèi zi	一
一旦	yī dàn	一
一路	yī lù	一
一致	yī zhì	一
依然	yī rán	亻
移动	yí dòng	禾
移民	yí mín	禾
遗憾	yí hàn	辶
疑问	yí wèn	疋
乙	yǐ	乙
以及	yǐ jí	人
以来	yǐ lái	人
义务	yì wù	丿
议论	yì lùn	讠
意外	yì wài	心
意义	yì yì	心
因而	yīn ér	囗
因素	yīn sù	囗
银	yín	钅
应付	yìng fu	广
应聘	yìng pìn	广
应用	yìng yòng	广
英俊	yīng jùn	艹
英雄	yīng xióng	艹
迎接	yíng jiē	辶
营养	yíng yǎng	艹
营业	yíng yè	艹
影子	yǐng zi	彡
硬币	yìng bì	石
硬件	yìng jiàn	石
拥抱	yōng bào	扌
拥挤	yōng jǐ	扌
勇气	yǒng qì	力
用途	yòng tú	用
优惠	yōu huì	亻
优美	yōu měi	亻
优势	yōu shì	亻
悠久	yōu jiǔ	心
犹豫	yóu yù	犭
邮局	yóu jú	阝
油炸	yóu zhá	氵
游览	yóu lǎn	氵
有利	yǒu lì	月
幼儿园	yòu ér yuán	幺
娱乐	yú lè	女
与其	yǔ qí	一
宇宙	yǔ zhòu	宀
语气	yǔ qì	讠
玉米	yù mǐ	玉
预报	yù bào	页
预订	yù dìng	页
预防	yù fáng	页
元旦	Yuán dàn	儿
原料	yuán liào	厂
原则	yuán zé	厂
缘故	yuán gù	纟
愿望	yuàn wàng	心
晕	yūn	日
运气	yùn qi	辶
运输	yùn shū	辶
运用	yùn yòng	辶
灾害	zāi hài	火
再三	zài sān	冂
赞成	zàn chéng	贝
赞美	zàn měi	贝
糟糕	zāo gāo	米
造成	zào chéng	辶
则	zé	刂
责备	zé bèi	贝
摘	zhāi	扌
粘贴	zhān tiē	米
展开	zhǎn kāi	尸
展览	zhǎn lǎn	尸
占线	zhàn xiàn	⺊
战争	zhàn zhēng	戈
长途	cháng tú	长
涨	zhǎng	氵
掌握	zhǎng wò	手
账户	zhàng hù	贝
招待	zhāo dài	扌
召开	zhào kāi	口
照常	zhào cháng	灬
哲学	zhé xué	口
着凉	zháo liáng	目
针对	zhēn duì	钅
珍惜	zhēn xī	王
真理	zhēn lǐ	目
真实	zhēn shí	目
诊断	zhěn duàn	讠
枕头	zhěn tou	木
阵	zhèn	阝
振动	zhèn dòng	扌
争论	zhēng lùn	亅
争取	zhēng qǔ	亅
征求	zhēng qiú	彳
挣钱	zhèng qián	扌
睁	zhēng	目
整个	zhěng gè	攵
整体	zhěng tǐ	攵
正	zhēng	止
证件	zhèng jiàn	讠
证据	zhèng jù	讠
政策	zhèng cè	攵
政府	zhèng fǔ	攵
政治	zhèng zhì	攵
支	Zhī	支
支票	zhī piào	支
执行	zhí xíng	扌
执照	zhí zhào	扌
直	Zhí	目
指导	zhǐ dǎo	扌
指挥	zhǐ huī	扌
至今	zhì jīn	至
至于	zhì yú	至
制定	zhì dìng	刂
制度	zhì dù	刂
制作	zhì zuò	刂
治疗	zhì liáo	氵
秩序	zhì xù	禾
智慧	zhì huì	日
中介	zhōng jiè	丨
中心	zhōng xīn	丨
中旬	zhōng xún	丨
钟	Zhōng	钅
重	chóng	里
重复	chóng fù	里
重量	zhòng liàng	里
周到	zhōu dào	口
竹子	zhú zi	竹
逐步	zhú bù	辶
主持	zhǔ chí	丶
主观	zhǔ guān	丶
主人	zhǔ rén	丶
主席	zhǔ xí	丶
主张	zhǔ zhāng	丶
煮	zhǔ	灬
嘱咐	zhǔ fù	口
注册	zhù cè	氵
祝福	zhù fú	礻
抓紧	zhuā jǐn	扌
专家	zhuān jiā	一
专心	zhuān xīn	一
转变	zhuǎn biàn	车
转告	zhuǎn gào	车
装	zhuāng	衣
装饰	zhuāng shì	衣
状况	zhuàng kuàng	犬
状态	zhuàng tài	犬
追求	zhuī qiú	辶
咨询	zī xún	口
姿势	zī shì	女
资格	zī gé	贝
资金	zī jīn	贝
资料	zī liào	贝
资源	Zī yuán	贝
紫	zǐ	糸
字幕	zì mù	子
自从	zì cóng	自
自动	zì dòng	自
自豪	zì háo	自
自觉	zì jué	自
自私	zì sī	自
自信	zì xìn	自
自由	zì yóu	自
自愿	zì yuàn	自
宗教	zōng jiào	宀
综合	zōng hé	纟
总裁	zǒng cái	心
总共	zǒng gòng	心
总理	zǒng lǐ	心
总算	zǒng suàn	心
总统	zǒng tǒng	心
总之	zǒng zhī	心
阻止	zǔ zhǐ	阝
组合	zǔ hé	纟
祖国	zǔ guó	礻
祖先	zǔ xiān	礻
最初	zuì chū	曰
罪犯	zuì fàn	罒
醉	zuì	酉
尊敬	zūn jìng	寸
遵守	zūn shǒu	辶
作品	zuò pǐn	亻
作为	zuò wéi	亻
作文	zuò wén	亻
''';

const hsk6Str = '''
呵	ā	口
哎哟	āi yō	口
挨	āi	扌
癌症	ái zhèng	疒
爱不释手	ài bù shì shǒu	爫
爱戴	ài dài	爫
暧昧	ài mèi	日
安居乐业	ān jū lè yè	宀
安宁	Ān níng	宀
安详	ān xiáng	宀
安置	ān zhì	宀
按摩	àn mó	扌
案件	àn jiàn	木
案例	àn lì	木
暗示	àn shì	日
昂贵	áng guì	日
凹凸	āo tū	凵
熬	āo	灬
奥秘	ào mì	大
扒	bā	扌
疤	bā	疒
拔苗助长	bá miáo zhù zhǎng	扌
把关	bǎ guān	扌
把手	bǎ shǒu	扌
把戏	bǎ xì	扌
霸道	bà dào	雨
巴不得	bā bu de	巳
巴结	bā jie	巳
罢工	bà gōng	罒
掰	bāi	手
百分点	bǎi fēn diǎn	白
摆脱	bǎi tuō	扌
败坏	bài huài	贝
拜访	bài fǎng	手
拜年	bài nián	手
拜托	bài tuō	手
颁布	bān bù	页
颁发	bān fā	页
斑纹	bān wén	文
版本	bǎn běn	片
半途而废	bàn tú ér fèi	十
伴侣	bàn lǚ	亻
伴随	bàn suí	亻
扮演	bàn yǎn	扌
绑架	bǎng jià	纟
榜样	bǎng yàng	木
磅	bàng	石
包庇	bāo bì	勹
包袱	bāo fu	勹
包围	bāo wéi	勹
包装	bāo zhuāng	勹
薄弱	bó ruò	艹
饱和	bǎo hé	饣
饱经沧桑	bǎo jīng cāng sāng	饣
保管	bǎo guǎn	亻
保密	bǎo mì	亻
保姆	bǎo mǔ	亻
保守	bǎo shǒu	亻
保卫	bǎo wèi	亻
保养	bǎo yǎng	亻
保障	bǎo zhàng	亻
保重	bǎo zhòng	亻
报仇	bào chóu	扌
报酬	bào chou	扌
报答	bào dá	扌
报到	bào dào	扌
报复	bào fù	扌
报社	bào shè	扌
报销	bào xiāo	扌
抱负	bào fù	扌
抱怨	bào yuàn	扌
暴力	bào lì	日
暴露	bào lù	日
爆发	bào fā	火
爆炸	bào zhà	火
卑鄙	bēi bǐ	十
悲哀	bēi āi	心
悲惨	bēi cǎn	心
北极	běi jí	匕
贝壳	bèi ké	贝
备份	bèi fèn	夂
备忘录	bèi wàng lù	夂
背叛	bèi pàn	⺼
背诵	bèi sòng	⺼
被动	bèi dòng	衤
被告	bèi gào	衤
奔波	bēn bō	大
奔驰	Bēn chí	大
本能	běn néng	木
本钱	běn qián	木
本人	běn rén	木
本身	běn shēn	木
本事	běn shì	木
本着	běn zhe	木
笨拙	bèn zhuō	⺮
崩溃	bēng kuì	山
甭	béng	用
迸发	bèng fā	辶
蹦	bèng	足
逼迫	bī pò	辶
鼻涕	bí tì	鼻
比方	bǐ fang	比
比喻	bǐ yù	比
比重	bǐ zhòng	比
必定	bì dìng	心
闭塞	bì sè	门
弊病	bì bìng	廾
弊端	bì duān	廾
碧玉	bì yù	石
臂	bì	⺼
边疆	biān jiāng	辶
边界	biān jiè	辶
边境	biān jìng	辶
边缘	biān yuán	辶
编织	biān zhī	纟
鞭策	biān cè	革
贬低	biǎn dī	贝
贬义	biǎn yì	贝
扁	Piān	户
变故	biàn gù	又
变迁	biàn qiān	又
变质	biàn zhì	又
便利	biàn lì	亻
便条	biàn tiáo	亻
便于	biàn yú	亻
遍布	biàn bù	辶
辨认	biàn rèn	辛
辩护	biàn hù	辛
辩解	biàn jiě	辛
辩证	biàn zhèng	辛
辫子	biàn zi	辛
标本	biāo běn	木
标记	biāo jì	木
标题	biāo tí	木
飙升	biāo shēng	风
表决	biǎo jué	衣
表态	biǎo tài	衣
表彰	biǎo zhāng	衣
憋	biē	心
别扭	biè niu	刂
别墅	bié shù	刂
别致	bié zhì	刂
濒临	bīn lín	氵
冰雹	bīng báo	冫
并存	bìng cún	干
并非	bìng fēi	干
并列	bìng liè	干
拨打	bō dǎ	扌
波浪	bō làng	氵
波涛汹涌	bō tāo xiōng yǒng	氵
剥削	bō xuē	刂
播放	bō fàng	扌
播种	bō zhǒng	扌
伯母	bó mǔ	亻
博大精深	bó dà jīng shēn	十
博览会	bó lǎn huì	十
搏斗	bó dòu	扌
补偿	bǔ cháng	衤
补救	bǔ jiù	衤
补贴	bǔ tiē	衤
哺乳	bǔ rǔ	口
捕捉	bǔ zhuō	扌
不得已	bù dé yǐ	一
不妨	bù fáng	一
不敢当	bù gǎn dāng	一
不顾	bù gù	一
不禁	bù jīn	一
不堪	bù kān	一
不可思议	bù kě sī yì	一
不愧	bù kuì	一
不料	bù liào	一
不时	bù shí	一
不惜	bù xī	一
不相上下	bù xiāng shàng xià	一
不像话	bù xiàng huà	一
不屑一顾	bù xiè yī gù	一
不言而喻	bù yán ér yù	一
不由得	bù yóu de	一
不择手段	bù zé shǒu duàn	一
不止	bù zhǐ	一
布告	bù gào	巾
布局	bù jú	巾
布置	bù zhì	巾
步伐	bù fá	止
部署	bù shǔ	阝
部位	bù wèi	阝
才干	cái gàn	扌
财富	cái fù	贝
财务	cái wù	贝
财政	cái zhèng	贝
裁缝	cái féng	衣
裁判	cái pàn	衣
裁员	cái yuán	衣
采购	cǎi gòu	釆
采集	cǎi jí	釆
采纳	cǎi nà	釆
彩票	cǎi piào	彡
参谋	cān móu	厶
参照	cān zhào	厶
残酷	cán kù	歹
残留	cán liú	歹
残忍	cán rěn	歹
灿烂	càn làn	火
仓促	cāng cù	人
仓库	cāng kù	人
苍白	cāng bái	艹
舱	cāng	舟
操劳	cāo láo	扌
操练	cāo liàn	扌
操纵	cāo zòng	扌
操作	cāo zuò	扌
嘈杂	cáo zá	口
草案	cǎo àn	艹
草率	cǎo shuài	艹
侧面	cè miàn	亻
测量	cè liáng	氵
策略	cè lu:è	⺮
策划	cè huà	⺮
层出不穷	céng chū bù qióng	尸
层次	céng cì	尸
查获	chá huò	木
岔	chà	山
诧异	chà yì	讠
差距	chā jù	工
柴油	chái yóu	木
搀	chān	扌
馋	chán	饣
缠绕	chán rào	纟
产业	chǎn yè	亠
阐述	chǎn shù	门
颤抖	chàn dǒu	页
昌盛	chāng shèng	日
猖狂	chāng kuáng	犭
尝试	cháng shì	⺌
偿还	cháng huán	亻
常年	cháng nián	巾
常务	cháng wù	巾
场合	chǎng hé	土
场面	chǎng miàn	土
场所	chǎng suǒ	土
畅通	chàng tōng	日
畅销	chàng xiāo	日
倡导	chàng dǎo	亻
倡议	chàng yì	亻
敞开	chǎng kāi	攵
钞票	chāo piào	钅
超级	chāo jí	走
超越	chāo yuè	走
朝气蓬勃	zhāo qì péng bó	月
嘲笑	cháo xiào	口
潮流	cháo liú	氵
潮湿	cháo shī	氵
撤退	chè tuì	扌
撤销	chè xiāo	扌
沉淀	chén diàn	氵
沉闷	chén mèn	氵
沉思	chén sī	氵
沉着	chén zhuó	氵
沉重	chén zhòng	氵
陈旧	chén jiù	阝
陈列	chén liè	阝
陈述	chén shù	阝
称号	chēng hào	禾
称心如意	chèn xīn rú yì	禾
成本	chéng běn	戈
成交	chéng jiāo	戈
成天	chéng tiān	戈
成效	chéng xiào	戈
成心	chéng xīn	戈
成员	chéng yuán	戈
呈现	chéng xiàn	口
承办	chéng bàn	手
承包	chéng bāo	手
承诺	chéng nuò	手
诚挚	chéng zhì	讠
城堡	chéng bǎo	土
乘务员	chéng wù yuán	丿
惩罚	chéng fá	心
澄清	chéng qīng	氵
橙	chéng	木
秤	chēng	禾
吃苦	chī kǔ	口
吃力	chī lì	口
池塘	chí táng	氵
迟缓	chí huǎn	辶
迟疑	chí yí	辶
持久	chí jiǔ	扌
赤道	chì dào	赤
赤字	chì zì	赤
充当	chōng dāng	儿
充沛	chōng pèi	儿
充实	chōng shí	儿
充足	chōng zú	儿
冲动	chōng dòng	冫
冲击	chōng jī	冫
冲突	chōng tū	冫
崇拜	chóng bài	山
崇高	chóng gāo	山
崇敬	chóng jìng	山
抽空	chōu kòng	扌
稠密	chóu mì	禾
筹备	chóu bèi	⺮
踌躇	chóu chú	足
丑恶	chǒu è	一
出路	chū lù	凵
出卖	chū mài	凵
出身	chū shēn	凵
出神	chū shén	凵
出息	chū xī	凵
出洋相	chū yáng xiàng	凵
初步	chū bù	刀
储备	chǔ bèi	亻
储存	chǔ cún	亻
储蓄	chǔ xù	亻
处分	chǔ fèn	夂
处境	chǔ jìng	夂
处置	chǔ zhì	夂
畜牧	xù mù	田
触犯	chù fàn	角
川流不息	chuān liú bù xī	川
穿越	chuān yuè	穴
传达	chuán dá	亻
传单	chuán dān	亻
传记	zhuàn jì	亻
传授	chuán shòu	亻
船舶	chuán bó	舟
喘气	chuǎn qì	口
串	chuàn	丨
床单	chuáng dān	广
幢	chuáng	巾
创立	chuàng lì	刂
创新	chuàng xīn	刂
创业	chuàng yè	刂
创作	chuàng zuò	刂
吹牛	chuī niú	口
吹捧	chuī pěng	口
垂直	chuí zhí	土
锤	chuí	钅
纯粹	chún cuì	纟
纯洁	chún jié	纟
词汇	cí huì	讠
慈祥	cí xiáng	心
雌雄	cí xióng	隹
次品	cì pǐn	欠
次序	cì xù	欠
伺候	cì hou	亻
刺	cī	刂
从容不迫	cóng róng bù pò	人
丛	cóng	一
凑合	còu he	冫
粗鲁	cū lǔ	米
窜	cuàn	穴
摧残	cuī cán	扌
脆弱	cuì ruò	⺼
搓	cuō	扌
磋商	cuō shāng	石
挫折	cuò zhé	扌
搭	dā	扌
搭档	dā dàng	扌
搭配	dā pèi	扌
达成	dá chéng	辶
答辩	dá biàn	⺮
答复	dá fù	⺮
打包	dǎ bāo	扌
打官司	dǎ guān si	扌
打击	dǎ jī	扌
打架	dǎ jià	扌
打量	dǎ liang	扌
打猎	dǎ liè	扌
打仗	dǎ zhàng	扌
大不了	dà bù liǎo	大
大臣	dà chén	大
大伙儿	dà huǒ r	大
大厦	dà shà	大
大肆	dà sì	大
大体	dà tǐ	大
大意	dà yì	大
大致	dà zhì	大
歹徒	dǎi tú	歹
逮捕	dài bǔ	辶
代价	dài jià	亻
代理	dài lǐ	亻
带领	dài lǐng	巾
怠慢	dài màn	心
担保	dān bǎo	扌
胆怯	dǎn qiè	⺼
诞辰	dàn chén	讠
诞生	dàn shēng	讠
弹性	tán xìng	弓
淡季	dàn jì	氵
淡水	Dàn shuǐ	氵
蛋白质	dàn bái zhì	虫
当场	dāng chǎng	⺌
当初	dāng chū	⺌
当面	dāng miàn	⺌
当前	dāng qián	⺌
当事人	dāng shì rén	⺌
当务之急	dāng wù zhī jí	⺌
当心	dāng xīn	⺌
当选	dāng xuǎn	⺌
党	Dǎng	儿
档案	dàng àn	木
档次	dàng cì	木
导弹	dǎo dàn	寸
导航	dǎo háng	寸
导向	dǎo xiàng	寸
岛屿	dǎo yǔ	山
捣乱	dǎo luàn	扌
倒闭	dǎo bì	亻
盗窃	dào qiè	皿
稻谷	dào gǔ	禾
地步	dì bù	土
地势	dì shì	土
地质	dì zhì	土
得不偿失	dé bù cháng shī	彳
得力	dé lì	彳
得天独厚	dé tiān dú hòu	彳
得罪	dé zuì	彳
灯笼	dēng lóng	火
登陆	dēng lù	癶
登录	dēng lù	癶
蹬	dēng	足
等级	děng jí	⺮
瞪	dèng	目
堤坝	dī bà	土
敌视	dí shì	舌
抵达	dǐ dá	扌
抵抗	dǐ kàng	扌
抵制	dǐ zhì	扌
递增	dì zēng	辶
颠簸	diān bǒ	页
颠倒	diān dǎo	页
典礼	diǎn lǐ	八
典型	diǎn xíng	八
点缀	diǎn zhuì	灬
电源	diàn yuán	曰
垫	diàn	土
惦记	diàn jì	忄
奠定	diàn dìng	大
叼	diāo	口
雕刻	diāo kè	隹
雕塑	diāo sù	隹
吊	diào	口
调动	diào dòng	讠
调和	tiáo hé	讠
调剂	tiáo jì	讠
调节	tiáo jié	讠
调解	tiáo jiě	讠
调料	tiáo liào	讠
跌	diē	足
叮嘱	dīng zhǔ	口
盯	dīng	目
定期	dìng qī	宀
定义	dìng yì	宀
丢人	diū rén	一
丢三落四	diū sān là sì	一
东道主	dōng dào zhǔ	一
东张西望	dōng zhāng xī wàng	一
董事长	dǒng shì zhǎng	艹
动荡	dòng dàng	力
动机	dòng jī	力
动静	dòng jìng	力
动力	dòng lì	力
动脉	dòng mài	力
动身	dòng shēn	力
动手	dòng shǒu	力
动态	dòng tài	力
动员	dòng yuán	力
冻结	dòng jié	冫
栋	dòng	木
洞穴	dòng xué	氵
都市	dū shì	阝
兜	dōu	儿
陡峭	dǒu qiào	阝
斗争	dòu zhēng	斗
督促	dū cù	目
毒品	dú pǐn	母
独裁	dú cái	犭
堵塞	dǔ sè	土
赌博	dǔ bó	贝
杜绝	dù jué	木
端	duān	立
端午节	Duān wǔ jié	立
端正	duān zhèng	立
短促	duǎn cù	矢
断定	duàn dìng	斤
断断续续	duàn duàn xù xù	斤
断绝	duàn jué	斤
堆积	duī jī	土
队伍	duì wǔ	阝
对策	duì cè	寸
对称	duì chèn	寸
对付	duì fu	寸
对抗	duì kàng	寸
对立	duì lì	寸
对联	duì lián	寸
对应	duì yìng	寸
对照	duì zhào	寸
兑换	duì huàn	儿
兑现	duì xiàn	儿
顿时	dùn shí	页
多元化	duō yuán huà	夕
哆嗦	duō suo	口
堕落	duò luò	土
额外	é wài	页
恶化	è huà	心
恶心	ě xīn	心
掠夺	lu:è duó	扌
略微	lu:è wēi	田
遏制	è zhì	辶
恩怨	ēn yuàn	心
而已	ér yǐ	而
耳环	ěr huán	耳
二氧化碳	èr yǎng huà tàn	二
发布	fā bù	又
发财	fā cái	又
发呆	fā dāi	又
发动	fā dòng	又
发火	fā huǒ	又
发觉	fā jué	又
发射	fā shè	又
发誓	fā shì	又
发行	fā xíng	又
发炎	fā yán	又
发扬	fā yáng	又
发育	fā yù	又
法人	fǎ rén	氵
番	Pān	田
繁华	fán huá	糸
繁忙	fán máng	糸
繁体字	fán tǐ zì	糸
繁殖	fán zhí	糸
反驳	fǎn bó	又
反常	fǎn cháng	又
反倒	fǎn dào	又
反动	fǎn dòng	又
反感	fǎn gǎn	又
反抗	fǎn kàng	又
反馈	fǎn kuì	又
反面	fǎn miàn	又
反射	fǎn shè	又
反思	fǎn sī	又
反问	fǎn wèn	又
反之	fǎn zhī	又
泛滥	fàn làn	氵
范畴	fàn chóu	艹
贩卖	fàn mài	贝
方位	fāng wèi	方
方言	Fāng yán	方
方针	fāng zhēn	方
防守	fáng shǒu	阝
防疫	fáng yì	阝
防御	fáng yù	阝
防止	fáng zhǐ	阝
防治	fáng zhì	阝
纺织	fǎng zhī	纟
放大	fàng dà	攵
放射	fàng shè	攵
放手	fàng shǒu	攵
飞禽走兽	fēi qín zǒu shòu	飞
飞翔	fēi xiáng	飞
飞跃	fēi yuè	飞
非法	fēi fǎ	非
肥沃	féi wò	⺼
匪徒	fěi tú	匚
诽谤	fěi bàng	讠
废除	fèi chú	广
废墟	fèi xū	广
沸腾	fèi téng	氵
分辨	fēn biàn	刀
分寸	fēn cun	刀
分红	fēn hóng	刀
分解	fēn jiě	刀
分量	fēn liàng	刀
分裂	fēn liè	刀
分泌	fēn mì	刀
分明	fēn míng	刀
分歧	fēn qí	刀
分散	fēn sàn	刀
分手	fēn shǒu	刀
吩咐	fēn fù	口
坟墓	fén mù	土
粉末	fěn mò	米
粉色	fěn sè	米
粉碎	fěn suì	米
丰满	Fēng mǎn	丨
丰盛	fēng shèng	丨
丰收	fēng shōu	丨
风暴	fēng bào	风
风度	fēng dù	风
风光	fēng guāng	风
风气	fēng qì	风
风趣	fēng qù	风
风土人情	fēng tǔ rén qíng	风
风味	fēng wèi	风
封闭	fēng bì	寸
封建	fēng jiàn	寸
封锁	fēng suǒ	寸
锋利	fēng lì	钅
逢	féng	辶
奉献	fèng xiàn	大
否决	fǒu jué	口
敷衍	fū yǎn	攵
服气	fú qì	月
俘虏	fú lǔ	亻
符号	fú hào	⺮
幅度	fú dù	巾
福利	fú lì	礻
福气	fú qi	礻
辐射	fú shè	车
抚养	fǔ yǎng	扌
俯仰	fǔ yǎng	亻
辅助	fǔ zhù	车
腐败	fǔ bài	肉
腐烂	fǔ làn	肉
腐蚀	fǔ shí	肉
腐朽	fǔ xiǔ	肉
负担	fù dān	贝
附和	fù hè	阝
附件	fù jiàn	阝
附属	fù shǔ	阝
复活	fù huó	夊
复兴	Fù xīng	夊
副	fù	刂
副作用	fù zuò yòng	刂
富裕	Fù yù	宀
赋予	fù yǔ	贝
腹泻	fù xiè	⺼
覆盖	fù gài	覀
夫妇	fū fù	大
夫人	fū ren	大
改良	gǎi liáng	攵
盖章	gài zhāng	皿
甘心	gān xīn	甘
尴尬	gān gà	尢
感慨	gǎn kǎi	心
感染	gǎn rǎn	心
干旱	gān hàn	十
干劲	gàn jìn	十
干扰	gān rǎo	十
干涉	gān shè	十
干预	gān yù	十
杠杆	gàng gǎn	木
纲领	gāng lǐng	纟
岗位	gǎng wèi	山
港口	gǎng kǒu	氵
港湾	gǎng wān	氵
高超	gāo chāo	高
高潮	gāo cháo	高
高峰	gāo fēng	高
高考	gāo kǎo	高
高明	Gāo míng	高
高尚	gāo shàng	高
高涨	gāo zhǎng	高
稿件	gǎo jiàn	禾
告辞	gào cí	口
告诫	gào jiè	口
疙瘩	gē da	疒
割	gē	刂
搁	gē	扌
歌颂	gē sòng	欠
格局	gé jú	木
格式	gé shì	木
隔阂	gé hé	阝
隔离	gé lí	阝
个体	gè tǐ	丨
各抒己见	gè shū jǐ jiàn	口
给予	jǐ yǔ	纟
根深蒂固	gēn shēn dì gù	木
根源	gēn yuán	木
跟前	gēn qián	足
跟随	gēn suí	足
跟踪	gēn zōng	足
耕地	gēng dì	耒
更新	gēng xīn	曰
更正	gēng zhèng	曰
工夫	gōng fū	工
工艺品	gōng yì pǐn	工
公安局	gōng ān jú	八
公道	gōng dào	八
公告	gōng gào	八
公关	gōng guān	八
公民	gōng mín	八
公婆	gōng pó	八
公然	gōng rán	八
公认	gōng rèn	八
公式	gōng shì	八
公务	gōng wù	八
公正	gōng zhèng	八
公证	gōng zhèng	八
功课	gōng kè	力
功劳	gōng láo	力
功效	gōng xiào	力
攻击	gōng jī	攵
攻克	gōng kè	攵
供不应求	gōng bù yìng qiú	亻
供给	gōng jǐ	亻
宫殿	gōng diàn	宀
恭敬	gōng jìng	⺗
巩固	gǒng gù	工
共和国	gòng hé guó	八
共计	gòng jì	八
共鸣	gòng míng	八
勾结	gōu jié	勹
钩子	gōu zi	钅
构思	gòu sī	木
姑且	gū qiě	女
孤独	gū dú	子
孤立	gū lì	子
辜负	gū fù	辛
古董	gǔ dǒng	口
古怪	gǔ guài	口
股东	gǔ dōng	⺼
股份	gǔ fèn	⺼
骨干	gǔ gàn	骨
鼓动	gǔ dòng	鼓
固然	gù rán	囗
固有	gù yǒu	囗
固执	gù zhí	囗
故乡	gù xiāng	攵
故障	gù zhàng	攵
顾虑	gù lǜ	页
顾问	gù wèn	页
拐杖	guǎi zhàng	扌
关照	guān zhào	丷
观光	guān guāng	见
官方	guān fāng	宀
管辖	guǎn xiá	⺮
贯彻	guàn chè	贝
惯例	guàn lì	忄
灌溉	guàn gài	氵
罐	guàn	缶
光彩	guāng cǎi	儿
光辉	guāng huī	儿
光芒	guāng máng	儿
广阔	guǎng kuò	广
归根到底	guī gēn dào dǐ	彐
归还	guī huán	彐
归纳	guī nà	彐
规范	guī fàn	见
规格	guī gé	见
规划	guī huà	见
规章	guī zhāng	见
轨道	guǐ dào	车
贵族	guì zú	贝
跪	guì	足
棍棒	gùn bàng	木
国防	guó fáng	囗
国务院	Guó wù yuàn	囗
果断	guǒ duàn	木
过度	guò dù	辶
过渡	guò dù	辶
过奖	guò jiǎng	辶
过滤	guò lǜ	辶
过失	guò shī	辶
过问	guò wèn	辶
过瘾	guò yǐn	辶
过于	guò yú	辶
嗨	hāi	口
还原	huán yuán	辶
海拔	hǎi bá	氵
海滨	hǎi bīn	氵
含糊	hán hu	口
含义	hán yì	口
寒暄	hán xuān	宀
罕见	hǎn jiàn	⺳
捍卫	hàn wèi	扌
航空	háng kōng	舟
航天	háng tiān	舟
航行	háng xíng	舟
毫米	háo mǐ	毛
毫无	háo wú	毛
豪迈	háo mài	豕
好客	hào kè	女
号召	hào zhào	口
耗费	hào fèi	耒
合并	hé bìng	口
合成	hé chéng	口
合乎	hé hū	口
合伙	hé huǒ	口
合身	hé shēn	口
合算	hé suàn	口
和蔼	hé ǎi	口
和解	hé jiě	口
和睦	hé mù	口
和气	hé qi	口
和谐	hé xié	口
嘿	hēi	口
痕迹	hén jì	疒
狠心	hěn xīn	犭
恨不得	hèn bu de	忄
哼	hēng	口
轰动	hōng dòng	车
哄	hōng	口
烘	hōng	火
红包	hóng bāo	纟
宏观	hóng guān	宀
宏伟	hóng wěi	宀
洪水	hóng shuǐ	氵
喉咙	hóu lóng	口
吼	hǒu	口
后代	hòu dài	口
后顾之忧	hòu gù zhī yōu	口
后勤	hòu qín	口
候选	hòu xuǎn	亻
呼啸	hū xiào	口
呼吁	hū yù	口
忽略	hū lu:è	心
胡乱	hú luàn	⺼
湖泊	hú pō	氵
互联网	Hù lián wǎng	二
花瓣	huā bàn	艹
华丽	huá lì	十
华侨	Huá qiáo	十
化肥	huà féi	匕
化石	huà shí	匕
化验	huà yàn	匕
化妆	huà zhuāng	匕
划分	huà fēn	刂
画蛇添足	huà shé tiān zú	田
话筒	huà tǒng	讠
怀孕	huái yùn	忄
环节	huán jié	王
缓和	huǎn hé	纟
患者	huàn zhě	心
欢乐	huān lè	欠
荒凉	huāng liáng	艹
荒谬	huāng miù	艹
荒唐	huāng táng	艹
慌忙	huāng máng	忄
黄昏	huáng hūn	黄
恍然大悟	huǎng rán dà wù	忄
挥霍	huī huò	扌
辉煌	huī huáng	⺌
回报	huí bào	囗
回避	huí bì	囗
回顾	huí gù	囗
回收	huí shōu	囗
悔恨	huǐ hèn	忄
毁灭	huǐ miè	殳
汇报	huì bào	氵
会晤	huì wù	人
贿赂	huì lù	贝
昏迷	hūn mí	日
浑身	hún shēn	氵
混合	hùn hé	氵
混乱	hùn luàn	氵
混淆	hùn xiáo	氵
混浊	hùn zhuó	氵
活该	huó gāi	氵
活力	huó lì	氵
火箭	huǒ jiàn	火
火焰	huǒ yàn	火
火药	huǒ yào	火
或许	huò xǔ	戈
货币	huò bì	贝
讥笑	jī xiào	讠
饥饿	jī è	饣
机动	jī dòng	木
机构	jī gòu	木
机关	jī guān	木
机灵	jī ling	木
机密	jī mì	木
机械	jī xiè	木
机遇	jī yù	木
机智	jī zhì	木
迹象	jì xiàng	辶
基地	jī dì	土
基金	jī jīn	土
基因	jī yīn	土
激发	jī fā	氵
激励	jī lì	氵
激情	jī qíng	氵
及早	jí zǎo	又
吉祥	jí xiáng	口
级别	jí bié	纟
即便	jí biàn	卩
即将	jí jiāng	卩
极端	jí duān	木
极限	jí xiàn	木
急功近利	jí gōng jìn lì	心
急剧	jí jù	心
急切	jí qiè	心
急于求成	jí yú qiú chéng	心
急躁	jí zào	心
疾病	jí bìng	疒
集团	jí tuán	隹
嫉妒	jí dù	女
籍贯	jí guàn	⺮
计较	jì jiào	讠
记性	jì xing	讠
记载	jì zǎi	讠
纪要	jì yào	纟
忌讳	jì huì	心
技能	jì néng	扌
技巧	jì qiǎo	扌
季度	jì dù	子
季军	jì jūn	子
继承	jì chéng	纟
继往开来	jì wǎng kāi lái	纟
寂静	jì jìng	宀
寄托	jì tuō	宀
加工	jiā gōng	力
加剧	jiā jù	力
夹杂	jiā zá	一
佳肴	jiā yáo	亻
家常	jiā cháng	宀
家伙	jiā huo	宀
家属	jiā shǔ	宀
家喻户晓	jiā yù hù xiǎo	宀
假设	jiǎ shè	亻
假使	jiǎ shǐ	亻
尖端	jiān duān	小
坚定	jiān dìng	土
坚固	jiān gù	土
坚韧	jiān rèn	土
坚实	jiān shí	土
坚硬	jiān yìng	土
间谍	jiàn dié	门
间隔	jiàn gé	门
间接	jiàn jiē	门
艰难	jiān nán	又
兼职	jiān zhí	丷
监督	jiān dū	皿
监视	jiān shì	皿
监狱	jiān yù	皿
拣	jiǎn	扌
剪彩	jiǎn cǎi	刀
检讨	jiǎn tǎo	木
检验	jiǎn yàn	木
简化	jiǎn huà	⺮
简陋	jiǎn lòu	⺮
简体字	jiǎn tǐ zì	⺮
简要	jiǎn yào	⺮
见多识广	jiàn duō shí guǎng	见
见解	jiàn jiě	见
见闻	jiàn wén	见
见义勇为	jiàn yì yǒng wéi	见
健全	jiàn quán	亻
舰艇	jiàn tǐng	舟
溅	jiàn	氵
践踏	jiàn tà	足
鉴别	jiàn bié	金
鉴定	jiàn dìng	金
鉴于	jiàn yú	金
将近	jiāng jìn	丬
将军	Jiāng jūn	丬
僵硬	jiāng yìng	亻
奖励	jiǎng lì	大
奖赏	jiǎng shǎng	大
桨	jiǎng	木
降临	jiàng lín	阝
交叉	jiāo chā	亠
交代	jiāo dài	亠
交涉	jiāo shè	亠
交往	jiāo wǎng	亠
交易	jiāo yì	亠
娇气	jiāo qì	女
焦点	jiāo diǎn	灬
焦急	jiāo jí	灬
角落	jiǎo luò	角
搅拌	jiǎo bàn	扌
缴纳	jiǎo nà	纟
较量	jiào liàng	车
教养	jiào yǎng	攵
阶层	jiē céng	阝
皆	jiē	白
接连	jiē lián	扌
揭发	jiē fā	扌
揭露	jiē lù	扌
节奏	jié zòu	艹
杰出	jié chū	木
结晶	jié jīng	纟
结局	jié jú	纟
结算	jié suàn	纟
截至	jié zhì	戈
竭尽全力	jié jìn quán lì	立
解除	jiě chú	角
解雇	jiě gù	角
解剖	jiě pōu	角
解散	jiě sàn	角
解体	jiě tǐ	角
戒备	jiè bèi	戈
界限	jiè xiàn	田
借鉴	jiè jiàn	亻
借助	jiè zhù	亻
金融	jīn róng	金
津津有味	jīn jīn yǒu wèi	氵
尽快	jǐn kuài	尸
紧密	jǐn mì	糸
紧迫	jǐn pò	糸
锦绣前程	jǐn xiù qián chéng	钅
劲头	jìn tóu	力
近来	jìn lái	辶
近视	jìn shì	辶
进而	jìn ér	辶
进攻	jìn gōng	辶
进化	jìn huà	辶
进展	jìn zhǎn	辶
晋升	jìn shēng	日
浸泡	jìn pào	氵
经费	jīng fèi	纟
经商	jīng shāng	纟
经纬	jīng wěi	纟
茎	jīng	艹
惊动	jīng dòng	忄
惊奇	jīng qí	忄
惊讶	jīng yà	忄
兢兢业业	jīng jīng yè yè	儿
精打细算	jīng dǎ xì suàn	米
精华	jīng huá	米
精简	jīng jiǎn	米
精密	jīng mì	米
精确	jīng què	米
精通	jīng tōng	米
精心	jīng xīn	米
精益求精	jīng yì qiú jīng	米
精致	jīng zhì	米
井	Jǐng	二
颈椎	jǐng zhuī	页
警告	jǐng gào	言
警惕	jǐng tì	言
竞赛	jìng sài	立
竞选	jìng xuǎn	立
敬礼	jìng lǐ	攵
境界	jìng jiè	土
镜头	jìng tóu	钅
纠纷	jiū fēn	纟
纠正	jiū zhèng	纟
酒精	jiǔ jīng	酉
救济	jiù jì	攵
就近	jiù jìn	尢
就业	jiù yè	尢
就职	jiù zhí	尢
居住	jū zhù	户
拘留	jū liú	扌
拘束	jū shù	扌
鞠躬	jū gōng	革
局部	jú bù	尸
局面	jú miàn	尸
局势	jú shì	尸
局限	jú xiàn	尸
咀嚼	jǔ jué	口
沮丧	jǔ sàng	氵
举动	jǔ dòng	丶
举世闻名	jǔ shì wén míng	丶
举世瞩目	jǔ shì zhǔ mù	丶
举足轻重	jǔ zú qīng zhòng	丶
剧本	jù běn	刂
剧烈	jù liè	刂
据悉	jù xī	扌
聚精会神	jù jīng huì shén	耳
决策	jué cè	冫
绝望	jué wàng	纟
觉悟	jué wù	见
觉醒	jué xǐng	见
军队	jūn duì	车
卡通	kǎ tōng	卜
开采	kāi cǎi	廾
开除	kāi chú	廾
开阔	kāi kuò	廾
开朗	kāi lǎng	廾
开明	kāi míng	廾
开辟	kāi pì	廾
开水	kāi shuǐ	廾
开拓	kāi tuò	廾
开展	kāi zhǎn	廾
开支	kāi zhī	廾
刊登	kān dēng	刂
刊物	kān wù	刂
勘探	kān tàn	力
看待	kàn dài	目
看望	kàn wàng	目
慷慨	kāng kǎi	忄
扛	gāng	扌
考察	kǎo chá	耂
考古	kǎo gǔ	耂
考核	kǎo hé	耂
考验	kǎo yàn	耂
靠拢	kào lǒng	非
科目	kē mù	禾
颗粒	kē lì	页
磕	kē	石
可恶	kě wù	口
可观	kě guān	口
可口	kě kǒu	口
可笑	kě xiào	口
可行	kě xíng	口
渴望	kě wàng	氵
刻不容缓	kè bù róng huǎn	刂
客户	kè hù	宀
课题	kè tí	讠
恳切	kěn qiè	心
啃	kěn	口
坑	kēng	土
空白	kòng bái	穴
空洞	kōng dòng	穴
空前绝后	kōng qián jué hòu	穴
空隙	kòng xì	穴
空想	kōng xiǎng	穴
空虚	kōng xū	穴
孔	Kǒng	子
恐惧	kǒng jù	心
恐吓	kǒng hè	心
口气	kǒu qì	口
口腔	kǒu qiāng	口
口头	kǒu tóu	口
口音	kǒu yīn	口
枯竭	kū jié	木
枯燥	kū zào	木
苦尽甘来	kǔ jìn gān lái	艹
挎	kuà	扌
跨	kuà	足
快活	kuài huo	忄
宽敞	kuān chang	宀
款待	kuǎn dài	欠
款式	kuǎn shì	欠
框架	kuàng jià	木
筐	kuāng	⺮
况且	kuàng qiě	冫
旷课	kuàng kè	日
亏待	kuī dài	二
亏损	kuī sǔn	二
昆虫	kūn chóng	日
捆绑	kǔn bǎng	扌
扩充	kuò chōng	扌
扩散	kuò sàn	扌
扩张	kuò zhāng	扌
喇叭	lǎ ba	口
啦	lā	口
来历	lái lì	木
来源	lái yuán	木
栏目	lán mù	木
懒惰	lǎn duò	忄
狼狈	láng bèi	犭
朗读	lǎng dú	月
捞	lāo	扌
牢固	láo gù	牛
牢骚	láo sāo	牛
唠叨	láo dao	口
乐谱	yuè pǔ	丿
乐趣	lè qù	丿
乐意	lè yì	丿
雷达	léi dá	雨
类似	lèi sì	大
冷淡	lěng dàn	冫
冷酷	lěng kù	冫
冷却	lěng què	冫
愣	lèng	忄
黎明	lí míng	黍
礼节	lǐ jié	礻
里程碑	lǐ chéng bēi	里
理睬	lǐ cǎi	王
理所当然	lǐ suǒ dāng rán	王
理直气壮	lǐ zhí qì zhuàng	王
理智	lǐ zhì	王
力所能及	lì suǒ néng jí	力
力图	lì tú	力
力争	lì zhēng	力
历代	lì dài	厂
历来	lì lái	厂
立场	lì chǎng	立
立交桥	lì jiāo qiáo	立
立体	lì tǐ	立
立足	lì zú	立
利害	lì hài	刂
利率	lì lǜ	刂
例外	lì wài	亻
连年	lián nián	辶
连锁	lián suǒ	辶
连同	lián tóng	辶
联欢	lián huān	耳
联络	lián luò	耳
联盟	lián méng	耳
联想	Lián xiǎng	耳
廉洁	lián jié	广
良心	liáng xīn	艮
谅解	liàng jiě	讠
晾	liàng	日
辽阔	liáo kuò	辶
列举	liè jǔ	刂
临床	lín chuáng	丨
淋	lín	氵
吝啬	lìn sè	口
灵感	líng gǎn	彐
灵魂	líng hún	彐
灵敏	líng mǐn	彐
凌晨	líng chén	冫
零星	líng xīng	雨
领会	lǐng huì	页
领事馆	lǐng shì guǎn	页
领土	lǐng tǔ	页
领悟	lǐng wù	页
领先	lǐng xiān	页
领袖	lǐng xiù	页
伶俐	líng lì	亻
溜	liū	氵
流浪	liú làng	氵
流露	liú lù	氵
流氓	liú máng	氵
流通	liú tōng	氵
留恋	liú liàn	田
留念	liú niàn	田
留神	liú shén	田
笼罩	lǒng zhào	⺮
聋哑	lóng yǎ	耳
隆重	lóng zhòng	阝
垄断	lǒng duàn	龙
搂	lōu	扌
炉灶	lú zào	火
屡次	lǚ cì	尸
履行	lǚ xíng	尸
率领	shuài lǐng	玄
轮船	lún chuán	车
轮廓	lún kuò	车
轮胎	lún tāi	车
论坛	lùn tán	讠
论证	lùn zhèng	讠
啰唆	luō suo	罒
螺丝钉	luó sī dīng	虫
络绎不绝	luò yì bù jué	纟
落成	luò chéng	艹
落实	luò shí	艹
麻痹	má bì	麻
麻木	má mù	麻
麻醉	má zuì	麻
码头	mǎ tóu	石
嘛	má	口
埋伏	mái fú	土
埋没	mái mò	土
埋怨	mán yuàn	土
埋葬	mái zàng	土
迈	mài	辶
脉搏	mài bó	⺼
慢性	màn xìng	忄
漫画	màn huà	氵
漫长	màn cháng	氵
蔓延	màn yán	艹
忙碌	máng lù	忄
盲目	máng mù	目
茫茫	máng máng	艹
茫然	máng rán	艹
茂盛	mào shèng	艹
冒充	mào chōng	冂
没辙	méi zhé	氵
枚	Méi	木
媒介	méi jiè	女
媒体	méi tǐ	女
美观	měi guān	羊
美满	měi mǎn	羊
美妙	měi miào	羊
门诊	mén zhěn	门
萌芽	méng yá	艹
蒙	Méng	艹
猛烈	měng liè	犭
梦想	mèng xiǎng	木
眯	mí	目
弥补	mí bǔ	弓
弥漫	mí màn	弓
迷惑	mí huo	辶
迷人	mí rén	辶
迷失	mí shī	辶
迷信	mí xìn	辶
密度	mì dù	宀
密封	mì fēng	宀
免得	miǎn de	儿
免疫	miǎn yì	儿
勉励	miǎn lì	力
勉强	miǎn qiǎng	力
面貌	miàn mào	面
面子	miàn zi	面
描绘	miáo huì	扌
渺小	miǎo xiǎo	氵
灭亡	miè wáng	火
蔑视	miè shì	艹
民间	mín jiān	民
民用	mín yòng	民
敏感	mǐn gǎn	攵
敏捷	mǐn jié	攵
敏锐	mǐn ruì	攵
名次	míng cì	口
名额	míng é	口
名副其实	míng fù qí shí	口
名誉	míng yù	口
明明	míng míng	日
命名	mìng míng	口
摸索	mō suo	扌
模范	mó fàn	木
模式	mó shì	木
模型	mó xíng	木
模样	mú yàng	木
膜	mó	⺼
摩擦	mó cā	手
磨合	mó hé	石
魔鬼	mó guǐ	鬼
魔术	mó shù	鬼
抹杀	mǒ shā	扌
莫名其妙	mò míng qí miào	艹
墨水儿	mò shuǐ r	土
默默	mò mò	黑
谋求	móu qiú	讠
母语	mǔ yǔ	母
目睹	mù dǔ	目
目光	mù guāng	目
沐浴	mù yù	氵
嗯	ēn	口
拿手	ná shǒu	手
纳闷儿	nà mèn r	纟
耐用	nài yòng	而
难得	nán dé	又
难堪	nán kān	又
难免	nán miǎn	又
难能可贵	nán néng kě guì	又
恼火	nǎo huǒ	忄
内涵	nèi hán	入
内幕	nèi mù	入
内在	nèi zài	入
能量	néng liàng	⺼
拟定	nǐ dìng	扌
年度	nián dù	干
捏	niē	扌
宁肯	nìng kěn	宀
宁愿	nìng yuàn	宀
拧	níng	扌
凝固	níng gù	冫
凝聚	níng jù	冫
凝视	níng shì	冫
扭转	niǔ zhuǎn	扌
纽扣儿	niǔ kòu er	纟
农历	nóng lì	冖
浓厚	nóng hòu	氵
奴隶	nú lì	女
虐待	nu:è dài	虍
挪	nuó	扌
哦	é	口
欧洲	Oū zhōu	欠
殴打	ōu dǎ	殳
呕吐	ǒu tù	口
趴	pā	足
徘徊	pái huái	彳
排斥	pái chì	扌
排除	pái chú	扌
排放	pái fàng	扌
派别	pài bié	氵
派遣	pài qiǎn	氵
攀登	pān dēng	手
盘旋	pán xuán	皿
判决	pàn jué	刂
畔	pàn	田
庞大	páng dà	广
抛弃	pāo qì	扌
泡沫	pào mò	氵
培训	péi xùn	土
培育	péi yù	土
配备	pèi bèi	酉
配偶	pèi ǒu	酉
配套	pèi tào	酉
盆地	pén dì	皿
烹饪	pēng rèn	灬
捧	pěng	扌
批发	pī fā	扌
批判	pī pàn	扌
劈	pī	刀
皮革	pí gé	皮
疲惫	pí bèi	疒
疲倦	pí juàn	疒
屁股	pì gu	尸
譬如	pì rú	言
偏差	piān chā	亻
偏见	piān jiàn	亻
偏僻	piān pì	亻
偏偏	piān piān	亻
片断	piàn duàn	片
片刻	piàn kè	片
飘扬	piāo yáng	风
漂浮	piāo fú	氵
拼搏	pīn bó	扌
拼命	pīn mìng	扌
贫乏	pín fá	贝
贫困	pín kùn	贝
频繁	pín fán	页
频率	pín lǜ	页
品尝	pǐn cháng	口
品德	pǐn dé	口
品行	pǐn xíng	口
品质	pǐn zhì	口
平凡	píng fán	广
平面	píng miàn	广
平坦	píng tǎn	广
平行	píng xíng	广
平原	píng yuán	广
评估	píng gū	讠
评论	píng lùn	讠
屏障	píng zhàng	户
坡	pō	土
颇	Pō	页
迫不及待	pò bù jí dài	辶
迫害	pò hài	辶
破例	pò lì	石
魄力	pò lì	鬼
泼	pō	氵
扑	pū	扌
朴实	pǔ shí	木
普及	pǔ jí	日
铺	pù	钅
瀑布	pù bù	氵
曝光	bào guāng	日
凄凉	qī liáng	冫
期望	qī wàng	月
期限	qī xiàn	月
欺负	qī fu	欠
欺骗	qī piàn	欠
齐全	qí quán	齐
齐心协力	qí xīn xié lì	齐
奇妙	qí miào	大
歧视	qí shì	止
旗袍	qí páo	方
旗帜	qí zhì	方
乞丐	qǐ gài	乙
岂有此理	qǐ yǒu cǐ lǐ	山
启程	qǐ chéng	口
启示	qǐ shì	口
启事	qǐ shì	口
起草	qǐ cǎo	走
起初	qǐ chū	走
起伏	qǐ fú	走
起哄	qǐ hòng	走
起码	qǐ mǎ	走
起义	qǐ yì	走
起源	qǐ yuán	走
气概	qì gài	气
气功	qì gōng	气
气魄	qì pò	气
气色	qì sè	气
气势	qì shì	气
气味	qì wèi	气
气象	qì xiàng	气
气压	qì yā	气
迄今为止	qì jīn wéi zhǐ	辶
器材	qì cái	口
器官	qì guān	口
掐	qiā	扌
恰当	qià dàng	忄
恰到好处	qià dào hǎo chù	忄
恰巧	qià qiǎo	忄
洽谈	qià tán	氵
千方百计	qiān fāng bǎi jì	十
迁就	qiān jiù	辶
迁徙	qiān xǐ	辶
牵扯	qiān chě	大
牵制	qiān zhì	大
谦逊	qiān xùn	讠
签订	qiān dìng	⺮
签署	qiān shǔ	⺮
前景	qián jǐng	刂
前提	qián tí	刂
潜力	qián lì	氵
潜水	qián shuǐ	氵
潜移默化	qián yí mò huà	氵
谴责	qiǎn zé	讠
强迫	qiǎng pò	弓
强制	qiáng zhì	弓
抢劫	qiǎng jié	扌
抢救	qiǎng jiù	扌
桥梁	qiáo liáng	木
翘	qiáo	羽
切实	qiè shí	刀
锲而不舍	qiè ér bù shě	钅
亲热	qīn rè	立
亲身	qīn shēn	立
侵犯	qīn fàn	亻
钦佩	qīn pèi	钅
勤俭	qín jiǎn	力
勤恳	qín kěn	力
氢	qīng	气
轻而易举	qīng ér yì jǔ	车
倾听	qīng tīng	亻
倾向	qīng xiàng	亻
倾斜	qīng xié	亻
清澈	qīng chè	氵
清晨	qīng chén	氵
清除	qīng chú	氵
清洁	qīng jié	氵
清理	qīng lǐ	氵
清晰	qīng xī	氵
清醒	qīng xǐng	氵
清真	qīng zhēn	氵
情报	qíng bào	忄
情节	qíng jié	忄
情理	qíng lǐ	忄
情形	qíng xing	忄
晴朗	qíng lǎng	日
请柬	qǐng jiǎn	讠
请教	qǐng jiào	讠
请示	qǐng shì	讠
请帖	qǐng tiě	讠
丘陵	qiū líng	一
区分	qū fēn	匸
区域	qū yù	匸
曲折	qū zhé	曰
曲子	qǔ zi	曰
驱逐	qū zhú	马
屈服	qū fú	尸
渠道	qú dào	氵
取缔	qǔ dì	又
趣味	qù wèi	走
圈套	quān tào	囗
全局	quán jú	入
全力以赴	quán lì yǐ fù	入
权衡	quán héng	木
权威	quán wēi	木
权益	quán yì	木
拳头	quán tou	手
犬	quǎn	犬
缺口	quē kǒu	缶
缺席	quē xí	缶
缺陷	quē xiàn	缶
瘸	qué	疒
确保	què bǎo	石
确立	què lì	石
确切	què qiè	石
确信	què xìn	石
群众	qún zhòng	羊
染	rǎn	木
让步	ràng bù	讠
饶恕	ráo shù	饣
扰乱	rǎo luàn	扌
惹祸	rě huò	心
热泪盈眶	rè lèi yíng kuàng	灬
热门	rè mén	灬
人道	rén dào	人
人格	rén gé	人
人工	rén gōng	人
人家	rén jiā	人
人间	rén jiān	人
人士	rén shì	人
人为	rén wéi	人
人性	rén xìng	人
人质	rén zhì	人
仁慈	rén cí	亻
忍耐	rěn nài	心
忍受	rěn shòu	心
认定	rèn dìng	讠
认可	rèn kě	讠
任命	rèn mìng	亻
任性	rèn xìng	亻
任意	rèn yì	亻
任重道远	rèn zhòng dào yuǎn	亻
仍旧	réng jiù	亻
日新月异	rì xīn yuè yì	日
日益	rì yì	日
容貌	róng mào	宀
容纳	róng nà	宀
容器	róng qì	宀
容忍	róng rěn	宀
溶解	róng jiě	氵
融洽	róng qià	鬲
柔和	róu hé	木
揉	róu	扌
若干	ruò gān	艹
弱点	ruò diǎn	弓
撒谎	sā huǎng	扌
腮	sāi	⺼
三角	sān jiǎo	一
散布	sàn bù	攵
散发	sàn fā	攵
散文	sǎn wén	攵
丧失	sàng shī	十
嫂子	sǎo zi	女
色彩	sè cǎi	色
刹车	shā chē	刂
刹那	chà nà	刂
啥	shá	口
筛选	shāi xuǎn	⺮
山脉	shān mài	山
闪烁	shǎn shuò	门
擅长	shàn cháng	扌
擅自	shàn zì	扌
伤脑筋	shāng nǎo jīn	亻
商标	shāng biāo	口
上级	shàng jí	一
上进心	shàng jìn xīn	一
上任	shàng rèn	一
上瘾	shàng yǐn	一
上游	shàng yóu	一
捎	shāo	扌
梢	shāo	木
哨	shào	口
奢侈	shē chǐ	大
设立	shè lì	讠
设想	shè xiǎng	讠
设置	shè zhì	讠
社区	shè qū	礻
涉及	shè jí	氵
摄取	shè qǔ	扌
摄氏度	Shè shì dù	扌
申报	shēn bào	田
呻吟	shēn yín	口
绅士	shēn shì	纟
深奥	shēn ào	氵
深沉	shēn chén	氵
深情厚谊	shēn qíng hòu yì	氵
神奇	shén qí	礻
神气	shén qì	礻
神情	shén qíng	礻
神色	shén sè	礻
神圣	shén shèng	礻
神态	shén tài	礻
神仙	shén xiān	礻
审查	shěn chá	宀
审理	shěn lǐ	宀
审美	shěn měi	宀
审判	shěn pàn	宀
渗透	shèn tòu	氵
慎重	shèn zhòng	忄
生存	shēng cún	生
生机	shēng jī	生
生理	shēng lǐ	生
生疏	shēng shū	生
生态	shēng tài	生
生物	shēng wù	生
生效	shēng xiào	生
生锈	shēng xiù	生
生育	shēng yù	生
声明	shēng míng	士
声势	shēng shì	士
声誉	shēng yù	士
牲畜	shēng chù	牛
省会	shěng huì	目
胜负	shèng fù	⺼
盛	Shèng	皿
盛产	shèng chǎn	皿
盛开	shèng kāi	皿
盛情	shèng qíng	皿
盛行	shèng xíng	皿
尸体	shī tǐ	尸
失误	shī wù	大
失踪	shī zōng	大
师范	shī fàn	巾
施加	shī jiā	方
施展	shī zhǎn	方
十足	shí zú	十
石油	shí yóu	石
时差	shí chā	日
时常	shí cháng	日
时而	shí ér	日
时光	shí guāng	日
时机	shí jī	日
时事	shí shì	日
时装	shí zhuāng	日
实惠	shí huì	宀
实力	shí lì	宀
实施	shí shī	宀
实事求是	shí shì qiú shì	宀
实质	shí zhì	宀
使命	shǐ mìng	亻
世代	shì dài	一
世界观	shì jiè guān	一
示范	shì fàn	示
示威	shì wēi	示
示意	shì yì	示
事故	shì gù	亅
事迹	shì jì	亅
事件	shì jiàn	亅
事态	shì tài	亅
事务	shì wù	亅
事项	shì xiàng	亅
事业	shì yè	亅
势必	shì bì	力
势力	shì li	力
视力	shì lì	见
视线	shì xiàn	见
视野	shì yě	见
试图	shì tú	讠
试验	shì yàn	讠
是非	shì fēi	日
适宜	shì yí	辶
逝世	shì shì	辶
释放	shì fàng	釆
识别	shí bié	讠
拾	shè	扌
收藏	shōu cáng	攵
收缩	shōu suō	攵
收益	shōu yì	攵
收音机	shōu yīn jī	攵
手法	shǒu fǎ	手
手势	shǒu shì	手
手艺	shǒu yì	手
守护	shǒu hù	宀
首要	shǒu yào	首
受罪	shòu zuì	又
授予	shòu yǔ	扌
书法	shū fǎ	丨
书籍	shū jí	丨
书记	shū ji	丨
书面	shū miàn	丨
疏忽	shū hu	疋
舒畅	shū chàng	舌
束	Shù	木
束缚	shù fù	木
树立	shù lì	木
竖	shù	立
数	shǔ	攵
数额	shù é	攵
数目	shù mù	攵
耍	Shuǎ	而
衰老	shuāi lǎo	衣
衰退	shuāi tuì	衣
涮	shuàn	氵
双胞胎	shuāng bāo tāi	又
爽快	shuǎng kuai	爻
水利	shuǐ lì	水
水龙头	shuǐ lóng tóu	水
水泥	shuǐ ní	水
司法	sī fǎ	口
司令	sī lìng	口
私自	sī zì	禾
思念	sī niàn	心
思索	sī suǒ	心
思维	sī wéi	心
思绪	sī xù	心
斯文	sī wén	斤
死亡	sǐ wáng	歹
四肢	sì zhī	囗
饲养	sì yǎng	饣
肆无忌惮	sì wú jì dàn	聿
耸	sǒng	耳
搜索	sōu suǒ	扌
艘	sōu	舟
苏醒	sū xǐng	艹
俗话	sú huà	亻
素食	sù shí	糸
素质	sù zhì	糸
塑造	sù zào	土
诉讼	sù sòng	讠
算了	suàn le	⺮
算数	suàn shù	⺮
随即	suí jí	阝
随身	suí shēn	阝
随手	suí shǒu	阝
随意	suí yì	阝
岁月	suì yuè	山
隧道	suì dào	阝
损坏	sǔn huài	扌
索赔	suǒ péi	糸
索性	suǒ xìng	糸
塌	tā	土
踏实	tā shi	足
台风	tái fēng	口
太空	tài kōng	大
泰斗	tài dǒu	氺
贪婪	tān lán	贝
贪污	tān wū	贝
摊儿	tān r	扌
瘫痪	tān huàn	疒
坦白	tǎn bái	土
叹气	tàn qì	口
探测	tàn cè	扌
探索	tàn suǒ	扌
探讨	tàn tǎo	扌
探望	tàn wàng	扌
糖葫芦	táng hú lu	米
倘若	tǎng ruò	亻
掏	tāo	扌
滔滔不绝	tāo tāo bù jué	氵
陶瓷	táo cí	阝
淘气	táo qì	氵
淘汰	táo tài	氵
讨价还价	tǎo jià huán jià	讠
特定	tè dìng	牛
特色	tè sè	牛
特长	tè cháng	牛
提拔	tí bá	扌
提炼	tí liàn	扌
提示	tí shì	扌
提议	tí yì	扌
题材	tí cái	页
体谅	tǐ liàng	亻
体面	tǐ miàn	亻
体系	tǐ xì	亻
天才	tiān cái	大
天伦之乐	tiān lún zhī lè	大
天然气	tiān rán qì	大
天生	tiān shēng	大
天堂	tiān táng	大
天文	tiān wén	大
田径	tián jìng	田
舔	tiǎn	舌
挑拨	tiǎo bō	扌
挑剔	tiāo ti	扌
挑衅	tiǎo xìn	扌
条款	tiáo kuǎn	木
条理	tiáo lǐ	木
条约	tiáo yuē	木
跳跃	tiào yuè	足
亭子	tíng zi	亠
停顿	tíng dùn	亻
停泊	tíng bó	亻
停滞	tíng zhì	亻
挺拔	tǐng bá	扌
通货	tōng huò	辶
通俗	tōng sú	辶
通用	tōng yòng	辶
同胞	tóng bāo	口
同志	tóng zhì	口
铜矿	tóng kuàng	钅
童话	tóng huà	立
统筹兼顾	tǒng chóu jiān gù	纟
统计	tǒng jì	纟
统统	tǒng tǒng	纟
投机	tóu jī	扌
投降	tóu xiáng	扌
投票	tóu piào	扌
投掷	tóu zhì	扌
秃	tū	禾
突破	tū pò	穴
图案	tú àn	囗
徒弟	tú dì	彳
途径	tú jìng	辶
土壤	tǔ rǎng	土
涂抹	tú mǒ	氵
团结	tuán jié	囗
团体	tuán tǐ	囗
团圆	tuán yuán	囗
推测	tuī cè	扌
推翻	tuī fān	扌
推理	tuī lǐ	扌
推论	tuī lùn	扌
推销	tuī xiāo	扌
吞咽	tūn yàn	口
托运	tuō yùn	扌
拖延	tuō yán	扌
脱离	tuō lí	⺼
妥当	tuǒ dang	女
妥善	tuǒ shàn	女
妥协	tuǒ xié	女
椭圆	tuǒ yuán	木
唾沫	tuò mo	口
挖掘	wā jué	扌
娃娃	wá wa	女
瓦解	wǎ jiě	瓦
哇	wā	口
歪曲	wāi qū	止
外表	wài biǎo	夕
外界	wài jiè	夕
外向	wài xiàng	夕
外行	wài háng	夕
丸	wán	丶
完备	wán bèi	宀
完毕	wán bì	宀
玩弄	wán nòng	王
玩意儿	wán yì r	王
顽固	wán gù	页
顽强	wán qiáng	页
挽回	wǎn huí	扌
挽救	wǎn jiù	扌
惋惜	wǎn xī	忄
万分	wàn fēn	一
网络	Wǎng luò	网
往常	wǎng cháng	彳
往事	wǎng shì	彳
妄想	wàng xiǎng	女
危机	wēi jī	㔾
威风	wēi fēng	女
威力	wēi lì	女
威望	wēi wàng	女
威信	Wēi xìn	女
微不足道	wēi bù zú dào	彳
微观	wēi guān	彳
违背	wéi bèi	辶
唯独	wéi dú	口
维持	wéi chí	纟
维生素	wéi shēng sù	纟
维修	wéi xiū	纟
伪造	wěi zào	亻
委员	wěi yuán	女
卫星	wèi xīng	乛
为难	wéi nán	丶
为期	wéi qī	丶
为首	wéi shǒu	丶
未免	wèi miǎn	木
位于	wèi yú	亻
畏惧	wèi jù	田
胃口	wèi kǒu	⺼
慰问	wèi wèn	心
温带	wēn dài	氵
温和	wēn hé	氵
文凭	wén píng	文
文物	wén wù	文
文献	wén xiàn	文
文雅	wén yǎ	文
文艺	wén yì	文
问世	wèn shì	门
窝	wō	穴
乌黑	wū hēi	丿
污蔑	wū miè	氵
诬陷	wū xiàn	讠
无比	wú bǐ	无
无偿	wú cháng	无
无耻	wú chǐ	无
无从	wú cóng	无
无动于衷	wú dòng yú zhōng	无
无非	wú fēi	无
无精打采	wú jīng dǎ cǎi	无
无可奉告	wú kě fèng gào	无
无可奈何	wú kě nài hé	无
无赖	wú lài	无
无理取闹	wú lǐ qǔ nào	无
无能为力	wú néng wéi lì	无
无穷无尽	wú qióng wú jìn	无
无微不至	wú wēi bù zhì	无
无忧无虑	wú yōu wú lǜ	无
无知	wú zhī	无
武侠	wǔ xiá	止
武装	wǔ zhuāng	止
侮辱	wǔ rǔ	亻
舞蹈	wǔ dǎo	舛
勿	wù	勹
物美价廉	wù měi jià lián	牛
物资	wù zī	牛
误差	wù chā	讠
误解	wù jiě	讠
务必	wù bì	夂
务实	wù shí	夂
夕阳	xī yáng	夕
吸取	xī qǔ	口
昔日	xī rì	日
牺牲	xī shēng	牛
溪	xī	氵
熄灭	xī miè	火
膝盖	xī gài	⺼
习俗	xí sú	冫
袭击	xí jī	龙
媳妇	xí fù	女
喜闻乐见	xǐ wén lè jiàn	口
喜悦	xǐ yuè	口
系列	xì liè	糸
细胞	xì bāo	纟
细菌	xì jūn	纟
细致	xì zhì	纟
峡谷	xiá gǔ	山
狭隘	xiá ài	犭
狭窄	xiá zhǎi	犭
霞	xiá	雨
下属	xià shǔ	一
夏令营	xià lìng yíng	夊
先进	xiān jìn	儿
先前	xiān qián	儿
纤维	xiān wéi	纟
掀起	xiān qǐ	扌
鲜明	xiān míng	鱼
闲话	xián huà	门
弦	xián	弓
贤惠	xián huì	贝
衔接	xián jiē	彳
嫌	xián	女
嫌疑	xián yí	女
显著	xiǎn zhù	日
现场	xiàn chǎng	王
现成	xiàn chéng	王
现状	xiàn zhuàng	王
线索	xiàn suǒ	纟
宪法	xiàn fǎ	宀
陷害	xiàn hài	阝
陷入	xiàn rù	阝
馅儿	xiàn r	饣
乡镇	xiāng zhèn	幺
相差	xiāng chà	目
相等	xiāng děng	目
相辅相成	xiāng fǔ xiāng chéng	目
相应	xiāng yìng	目
镶嵌	xiāng qiàn	钅
响亮	xiǎng liàng	口
响应	xiǎng yìng	口
想方设法	xiǎng fāng shè fǎ	心
向导	xiàng dǎo	口
向来	xiàng lái	口
向往	xiàng wǎng	口
巷	xiàng	巳
消除	xiāo chú	氵
消毒	xiāo dú	氵
消防	xiāo fáng	氵
消耗	xiāo hào	氵
消极	xiāo jí	氵
销毁	xiāo huǐ	钅
小心翼翼	xiǎo xīn yì yì	小
肖像	xiào xiàng	⺼
效益	xiào yì	攵
协会	xié huì	十
协商	xié shāng	十
协议	xié yì	十
协助	xié zhù	十
携带	xié dài	扌
写作	xiě zuò	冖
泄露	xiè lù	氵
泄气	xiè qì	氵
屑	xiè	尸
谢绝	xiè jué	讠
心得	xīn dé	心
心灵	xīn líng	心
心态	xīn tài	心
心疼	xīn téng	心
心血	xīn xuè	心
心眼儿	xīn yǎn r	心
辛勤	xīn qín	辛
欣慰	xīn wèi	欠
欣欣向荣	xīn xīn xiàng róng	欠
新陈代谢	xīn chén dài xiè	斤
新郎	xīn láng	斤
新娘	xīn niáng	斤
新颖	xīn yǐng	斤
薪水	xīn shuǐ	艹
信赖	xìn lài	亻
信念	xìn niàn	亻
信仰	xìn yǎng	亻
信誉	xìn yù	亻
腥	xīng	⺼
刑事	xíng shì	刂
行列	háng liè	行
行政	xíng zhèng	行
形态	xíng tài	彡
兴高采烈	xìng gāo cǎi liè	八
兴隆	Xīng lóng	八
兴旺	xīng wàng	八
兴致勃勃	xìng zhì bó bó	八
幸好	xìng hǎo	干
性感	xìng gǎn	忄
性命	xìng mìng	忄
性能	xìng néng	忄
性情	xìng qíng	忄
凶恶	xiōng è	凵
凶手	xiōng shǒu	凵
胸怀	xiōng huái	⺼
胸膛	xiōng táng	⺼
雄厚	xióng hòu	隹
休养	xiū yǎng	亻
修复	xiū fù	亻
修建	xiū jiàn	亻
修理	xiū lǐ	亻
羞耻	xiū chǐ	羊
绣	xiù	纟
嗅觉	xiù jué	口
须知	xū zhī	彡
虚假	xū jiǎ	虍
虚荣	xū róng	虍
虚伪	xū wěi	虍
需求	xū qiú	雨
许可	xǔ kě	讠
序言	xù yán	广
酗酒	xù jiǔ	酉
宣誓	xuān shì	宀
宣扬	xuān yáng	宀
悬挂	xuán guà	心
悬念	xuán niàn	心
悬崖峭壁	xuán yá qiào bì	心
旋律	xuán lǜ	方
旋转	xuán zhuǎn	方
选拔	xuǎn bá	辶
选手	xuǎn shǒu	辶
削弱	xuē ruò	刂
学历	xué lì	子
学说	xué shuō	子
学位	xué wèi	子
雪上加霜	xuě shàng jiā shuāng	雨
血压	xuè yā	血
熏陶	xūn táo	灬
寻觅	xún mì	彐
巡逻	xún luó	巛
循环	xún huán	彳
循序渐进	xún xù jiàn jìn	彳
压迫	yā pò	厂
压岁钱	yā suì qián	厂
压缩	yā suō	厂
压抑	yā yì	厂
压榨	yā zhà	厂
压制	yā zhì	厂
押金	yā jīn	扌
亚军	yà jūn	一
烟花	yān huā	火
淹没	yān mò	氵
延期	yán qī	廴
延伸	yán shēn	廴
延续	yán xù	廴
严寒	yán hán	一
严禁	yán jìn	一
严峻	yán jùn	一
严厉	yán lì	一
严密	yán mì	一
言论	yán lùn	言
岩石	yán shí	山
沿海	yán hǎi	氵
炎热	yán rè	火
掩盖	yǎn gài	扌
掩护	yǎn hù	扌
掩饰	yǎn shì	扌
眼光	yǎn guāng	目
眼色	yǎn sè	目
眼神	yǎn shén	目
眼下	yǎn xià	目
演变	yǎn biàn	氵
演讲	yǎn jiǎng	氵
演习	yǎn xí	氵
演绎	yǎn yì	氵
演奏	yǎn zòu	氵
厌恶	yàn wù	厂
验收	yàn shōu	马
验证	yàn zhèng	马
氧气	yǎng qì	气
样品	yàng pǐn	木
谣言	yáo yán	讠
摇摆	yáo bǎi	扌
摇滚	yáo gǔn	扌
摇晃	yáo huàng	扌
遥控	yáo kòng	辶
遥远	yáo yuǎn	辶
咬牙切齿	yǎo yá qiè chǐ	口
要不然	yào bù rán	覀
要点	yào diǎn	覀
要命	yào mìng	覀
要素	yào sù	覀
耀眼	yào yǎn	羽
野蛮	yě mán	里
野心	yě xīn	里
一度	yī dù	一
一帆风顺	yī fān fēng shùn	一
一贯	yī guàn	一
一举两得	yī jǔ liǎng dé	一
一流	yī liú	一
一律	yī lǜ	一
一目了然	yī mù liǎo rán	一
一如既往	yī rú jì wǎng	一
一丝不苟	yī sī bù gǒu	一
一向	yī xiàng	一
一再	yī zài	一
衣裳	yī shang	衣
依次	yī cì	亻
依旧	yī jiù	亻
依据	yī jù	亻
依靠	yī kào	亻
依赖	yī lài	亻
依托	yī tuō	亻
仪器	yí qì	亻
仪式	yí shì	亻
遗产	yí chǎn	辶
遗传	yí chuán	辶
遗留	yí liú	辶
遗失	yí shī	辶
疑惑	yí huò	疋
以便	yǐ biàn	人
以免	yǐ miǎn	人
以往	yǐ wǎng	人
以至	yǐ zhì	人
以致	yǐ zhì	人
亦	yì	亠
异常	yì cháng	廾
抑制	yì zhì	扌
意料	yì liào	心
意识	yì shí	心
意图	yì tú	心
意味着	yì wèi zhe	心
意向	yì xiàng	心
意志	yì zhì	心
毅力	yì lì	殳
毅然	yì rán	殳
翼	Yì	羽
阴谋	yīn móu	阝
音响	yīn xiǎng	音
引导	yǐn dǎo	弓
引擎	yǐn qíng	弓
引用	yǐn yòng	弓
饮食	yǐn shí	饣
隐蔽	yǐn bì	阝
隐患	yǐn huàn	阝
隐瞒	yǐn mán	阝
隐私	yǐn sī	阝
隐约	yǐn yuē	阝
印刷	yìn shuā	卩
应酬	yìng chou	广
应邀	yìng yāo	广
英明	yīng míng	艹
英勇	yīng yǒng	艹
婴儿	yīng ér	女
迎面	yíng miàn	辶
盈利	yíng lì	皿
荧屏	yíng píng	艹
拥护	yōng hù	扌
拥有	yōng yǒu	扌
庸俗	yōng sú	广
永恒	yǒng héng	水
勇于	yǒng yú	力
涌现	yǒng xiàn	氵
踊跃	yǒng yuè	足
用功	yòng gōng	用
用户	yòng hù	用
优胜劣汰	yōu shèng liè tài	亻
优先	yōu xiān	亻
优异	yōu yì	亻
优越	yōu yuè	亻
忧郁	yōu yù	忄
犹如	yóu rú	犭
油腻	yóu nì	氵
油漆	yóu qī	氵
有条不紊	yǒu tiáo bù wěn	月
幼稚	yòu zhì	幺
诱惑	yòu huò	讠
渔民	yú mín	氵
愚蠢	yú chǔn	心
愚昧	yú mèi	心
舆论	yú lùn	车
与日俱增	yǔ rì jù zēng	一
予以	yǔ yǐ	亅
羽绒服	yǔ róng fú	羽
预料	yù liào	页
预期	yù qī	页
预赛	yù sài	页
预算	yù suàn	页
预先	yù xiān	页
预言	yù yán	页
预兆	yù zhào	页
欲望	yù wàng	欠
寓言	yù yán	宀
愈	yù	心
冤枉	yuān wang	冖
元首	yuán shǒu	儿
元素	yuán sù	儿
元宵节	Yuán xiāo jié	儿
园林	yuán lín	囗
原告	yuán gào	厂
原理	yuán lǐ	厂
原始	yuán shǐ	厂
原先	yuán xiān	厂
圆满	yuán mǎn	囗
源泉	yuán quán	氵
约束	yuē shù	纟
岳父	yuè fù	山
孕育	yùn yù	子
运算	yùn suàn	辶
运行	yùn xíng	辶
酝酿	yùn niàng	酉
熨	yù	火
蕴藏	yùn cáng	艹
杂技	zá jì	木
杂交	zá jiāo	木
砸	zá	石
咋	zǎ	口
灾难	zāi nàn	火
栽培	zāi péi	木
宰	zǎi	宀
再接再厉	zài jiē zài lì	冂
在乎	zài hu	土
在意	zài yì	土
攒	cuán	扌
暂且	zàn qiě	日
赞叹	zàn tàn	贝
赞同	zàn tóng	贝
赞扬	zàn yáng	贝
赞助	zàn zhù	贝
遭受	zāo shòu	辶
遭殃	zāo yāng	辶
遭遇	zāo yù	辶
糟蹋	zāo tà	米
造反	zào fǎn	辶
造型	zào xíng	辶
噪音	zào yīn	口
责怪	zé guài	贝
贼	zéi	贝
增添	zēng tiān	土
赠送	zèng sòng	贝
扎	zhā	扌
扎实	zhā shi	扌
渣	zhā	氵
眨	zhǎ	目
诈骗	zhà piàn	讠
摘要	zhāi yào	扌
债券	zhài quàn	亻
沾光	zhān guāng	氵
瞻仰	zhān yǎng	目
斩钉截铁	zhǎn dīng jié tiě	车
展示	zhǎn shì	尸
展望	zhǎn wàng	尸
展现	zhǎn xiàn	尸
崭新	zhǎn xīn	山
占据	zhàn jù	⺊
占领	zhàn lǐng	⺊
占有	zhàn yǒu	⺊
战斗	zhàn dòu	戈
战略	zhàn lu:è	戈
战术	zhàn shù	戈
战役	zhàn yì	戈
章程	zhāng chéng	立
长辈	zhǎng bèi	长
帐篷	zhàng peng	巾
障碍	zhàng ài	阝
招收	zhāo shōu	扌
招投标	zhāo tóu biāo	扌
沼泽	zhǎo zé	氵
照料	zhào liào	灬
照样	zhào yàng	灬
照耀	zhào yào	灬
照应	zhào yìng	灬
遮挡	zhē dǎng	辶
折	shé	扌
折磨	zhé mó	扌
折腾	zhē teng	扌
着迷	zháo mí	目
着手	zhuó shǒu	目
着想	zhuó xiǎng	目
着重	zhuó zhòng	目
著作	zhù zuò	艹
侦探	zhēn tàn	亻
珍贵	zhēn guì	王
珍稀	zhēn xī	王
珍珠	zhēn zhū	王
真相	zhēn xiàng	目
真挚	zhēn zhì	目
斟酌	zhēn zhuó	斗
阵地	zhèn dì	阝
阵容	zhèn róng	阝
振奋	zhèn fèn	扌
振兴	Zhèn xīng	扌
镇定	zhèn dìng	钅
镇静	zhèn jìng	钅
镇压	zhèn yā	钅
震惊	zhèn jīng	雨
争端	zhēng duān	亅
争夺	zhēng duó	亅
争气	zhēng qì	亅
争先恐后	zhēng xiān kǒng hòu	亅
争议	zhēng yì	亅
征服	zhēng fú	彳
征收	zhēng shōu	彳
挣扎	zhēng zhá	扌
蒸发	zhēng fā	艹
整顿	zhěng dùn	攵
正当	zhèng dāng	止
正负	zhèng fù	止
正规	zhèng guī	止
正经	zhèng jīng	止
正气	zhèng qì	止
正义	zhèng yì	止
正月	Zhēng yuè	止
证实	zhèng shí	讠
证书	zhèng shū	讠
郑重	zhèng zhòng	阝
政权	zhèng quán	攵
症状	zhèng zhuàng	疒
支撑	zhī chēng	支
支出	zhī chū	支
支流	zhī liú	支
支配	zhī pèi	支
支援	zhī yuán	支
支柱	zhī zhù	支
枝	zhī	木
知觉	zhī jué	矢
知足常乐	zhī zú cháng lè	矢
脂肪	zhī fáng	⺼
直播	zhí bō	目
值班	zhí bān	亻
职能	zhí néng	耳
职位	zhí wèi	耳
职务	zhí wù	耳
殖民地	zhí mín dì	歹
指标	zhǐ biāo	扌
指定	zhǐ dìng	扌
指甲	zhǐ jia	扌
指令	zhǐ lìng	扌
指南针	zhǐ nán zhēn	扌
指示	zhǐ shì	扌
指望	zhǐ wàng	扌
指责	zhǐ zé	扌
志气	zhì qì	心
制裁	zhì cái	刂
制订	zhì dìng	刂
制服	zhì fú	刂
制约	zhì yuē	刂
制止	zhì zhǐ	刂
治安	zhì ān	氵
治理	zhì lǐ	氵
致辞	zhì cí	至
致力于	zhìlìyú	至
致使	zhì shǐ	至
智力	zhì lì	日
智能	zhì néng	日
智商	zhì shāng	日
滞留	zhì liú	氵
中断	zhōng duàn	丨
中立	zhōng lì	丨
中央	zhōng yāng	丨
忠诚	zhōng chéng	心
忠实	zhōng shí	心
终点	zhōng diǎn	纟
终究	zhōng jiū	纟
终年	zhōng nián	纟
终身	zhōng shēn	纟
终止	zhōng zhǐ	纟
衷心	zhōng xīn	衣
肿瘤	zhǒng liú	⺼
种子	zhǒng zi	禾
种族	zhǒng zú	禾
众所周知	zhòng suǒ zhōu zhī	人
重叠	chóng dié	里
重心	zhòng xīn	里
重阳节	Chóng yáng jié	里
州	zhōu	川
舟	zhōu	舟
周边	zhōu biān	口
周密	zhōu mì	口
周年	zhōu nián	口
周期	zhōu qī	口
周折	zhōu zhé	口
周转	zhōu zhuǎn	口
粥	yù	米
昼夜	zhòu yè	尸
皱纹	zhòu wén	皮
株	zhū	木
诸位	zhū wèi	讠
逐年	zhú nián	辶
主办	zhǔ bàn	丶
主导	zhǔ dǎo	丶
主管	zhǔ guǎn	丶
主流	zhǔ liú	丶
主权	zhǔ quán	丶
主题	zhǔ tí	丶
拄	zhǔ	扌
住宅	zhù zhái	亻
助理	zhù lǐ	力
助手	zhù shǒu	力
注射	zhù shè	氵
注视	zhù shì	氵
注释	zhù shì	氵
注重	zhù zhòng	氵
驻扎	zhù zhā	马
铸造	zhù zào	钅
拽	yè	扌
专程	zhuān chéng	一
专科	zhuān kē	一
专利	zhuān lì	一
专题	zhuān tí	一
专长	zhuān cháng	一
砖瓦	zhuān wǎ	石
转达	zhuǎn dá	车
转让	zhuǎn ràng	车
转移	zhuǎn yí	车
转折	zhuǎn zhé	车
庄严	zhuāng yán	广
庄重	zhuāng zhòng	广
装备	zhuāng bèi	衣
装卸	zhuāng xiè	衣
壮观	zhuàng guān	士
壮丽	zhuàng lì	士
壮烈	zhuàng liè	士
追悼	zhuī dào	辶
追究	zhuī jiū	辶
准则	zhǔn zé	冫
卓越	zhuó yuè	十
姿态	zī tài	女
资本	zī běn	贝
资产	zī chǎn	贝
资深	zī shēn	贝
资助	zī zhù	贝
滋味	zī wèi	氵
滋长	zī zhǎng	氵
字母	zì mǔ	子
自卑	zì bēi	自
自发	zì fā	自
自力更生	zì lì gēng shēng	自
自满	zì mǎn	自
自主	zì zhǔ	自
子弹	zǐ dàn	子
宗旨	zōng zhǐ	宀
棕色	zōng sè	木
踪迹	zōng jì	足
总而言之	zǒng ér yán zhī	心
总和	zǒng hé	心
纵横	zòng héng	纟
走廊	zǒu láng	走
走漏	zǒu lòu	走
走私	zǒu sī	走
揍	zòu	扌
租赁	zū lìn	禾
足以	zú yǐ	足
阻碍	zǔ ài	阝
阻拦	zǔ lán	阝
阻挠	zǔ náo	阝
组	Zǔ	纟
祖父	zǔ fù	礻
钻石	zuàn shí	钅
钻研	zuān yán	钅
嘴唇	zuǐ chún	口
尊严	zūn yán	寸
遵循	zūn xún	辶
琢磨	zhuó mó	王
左右	zuǒ yòu	工
作弊	zuò bì	亻
作废	zuò fèi	亻
作风	zuò fēng	亻
作息	zuò xī	亻
座右铭	zuò yòu míng	广
做东	zuò dōng	亻
做主	zuò zhǔ	亻
''';

/* the six levels in order */
const hskLevelStrs = [
  hsk1Str,
  hsk2Str,
  hsk3Str,
  hsk4Str,
  hsk5Str,
  hsk6Str
];

/* the words of one level ( 1 to 6 ), parsed once per call site */
List<HskWord> hskWords(int level) {
  final out = <HskWord>[];
  for (final line in hskLevelStrs[level - 1].split('\n')) {
    if (line.isEmpty) continue;
    final p1 = line.indexOf('\t');
    final p2 = line.indexOf('\t', p1 + 1);
    out.add(HskWord(line.substring(0, p1), line.substring(p1 + 1, p2),
        line.substring(p2 + 1)));
  }
  return out;
}
