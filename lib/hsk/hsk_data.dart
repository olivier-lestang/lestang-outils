/* The vocabulary of the HSK levels 1 to 4, the official word lists of
   the Chinese proficiency test ( Hanyu Shuiping Kaoshi, programme 2.0
   of 2012 ): one constant per level, one word per line, the simplified
   hanzi, a tab, then the pinyin reading.
   The electronic edition comes from the complete-hsk-vocabulary
   repository of drkameleon ( licence MIT ), which compiles the official
   lists; the lists of words themselves are facts.
   SPDX-License-Identifier: MIT. */

/* one class per word: the hanzi and its pinyin */
class HskWord {
  final String hanzi;
  final String pinyin;
  const HskWord(this.hanzi, this.pinyin);
}

const hsk1Str = '''
爱	ài
八	bā
爸爸	bà ba
杯子	bēi zi
北京	Běi jīng
本	běn
不	bù
不客气	bù kè qi
菜	cài
茶	chá
吃	chī
出租车	chū zū chē
打电话	dǎ diàn huà
大	dà
的	de
点	diǎn
电脑	diàn nǎo
电视	diàn shì
电影	diàn yǐng
东西	dōng xī
都	Dū
读	dòu
对不起	duì bu qǐ
多	duō
多少	duō shǎo
儿子	ér zi
二	èr
饭馆	fàn guǎn
飞机	fēi jī
分钟	fēn zhōng
高兴	gāo xìng
个	gě
工作	gōng zuò
狗	gǒu
汉语	Hàn yǔ
好	hǎo
喝	hē
和	Hé
很	hěn
后面	hòu mian
回	huí
会	huì
火车站	huǒ chē zhàn
几	jī
家	jiā
叫	jiào
今天	jīn tiān
九	jiǔ
开	kāi
看	kān
看见	kàn jiàn
块	kuài
来	lái
老师	lǎo shī
了	le
冷	Lěng
里	Lǐ
零	líng
六	liù
妈妈	mā ma
吗	má
买	mǎi
猫	māo
没	méi
没关系	méi guān xi
米饭	mǐ fàn
名字	míng zi
明天	míng tiān
哪	nǎ
那	Nā
呢	ne
能	Néng
你	nǐ
年	Nián
女儿	nǚ ér
朋友	péng you
漂亮	piào liang
苹果	píng guǒ
七	qī
前面	qián miàn
钱	Qián
请	qǐng
去	qù
热	rè
人	rén
认识	rèn shi
日	Rì
三	Sān
商店	shāng diàn
上	shǎng
上午	shàng wǔ
少	shǎo
什么	shén me
十	shí
时候	shí hou
是	shì
书	Shū
谁	shéi
水	Shuǐ
水果	shuǐ guǒ
睡觉	shuì jiào
说话	shuō huà
四	sì
岁	suì
他	tā
她	tā
太	tài
天气	tiān qì
听	yǐn
同学	tóng xué
喂	wéi
我	wǒ
我们	wǒ men
五	wǔ
喜欢	xǐ huan
下	xià
下午	xià wǔ
下雨	xià yǔ
先生	xiān sheng
现在	xiàn zài
想	xiǎng
小	xiǎo
小姐	xiǎo jie
些	xiē
写	xiě
谢谢	xiè xie
星期	xīng qī
学生	xué sheng
学习	xué xí
学校	xué xiào
一	yī
衣服	yī fu
医生	yī shēng
医院	yī yuàn
椅子	yǐ zi
有	yǒu
月	yuè
再见	zài jiàn
在	zài
怎么	zěn me
怎么样	zěn me yàng
这	zhè
中国	Zhōng guó
中午	zhōng wǔ
住	zhù
桌子	zhuō zi
字	zì
昨天	zuó tiān
坐	Zuò
做	zuò
''';

const hsk2Str = '''
吧	bā
白	Bái
百	Bǎi
帮助	bāng zhù
报纸	bào zhǐ
比	Bǐ
便宜	biàn yí
别	Bié
唱歌	chàng gē
出	chū
穿	chuān
船	chuán
次	cì
从	cóng
错	Cuò
打篮球	dǎ lán qiú
大家	dà jiā
但是	dàn shì
到	dào
得	dé
弟弟	dì di
第一	dì yī
懂	dǒng
房间	fáng jiān
非常	fēi cháng
服务员	fú wù yuán
高	Gāo
告诉	gào sù
哥哥	gē ge
给	gěi
公共汽车	gōng gòng qì chē
公斤	gōng jīn
公司	gōng sī
贵	guì
还	Huán
孩子	hái zi
好吃	hǎo chī
号	háo
黑	Hēi
红	Hóng
欢迎	huān yíng
回答	huí dá
机场	jī chǎng
鸡蛋	jī dàn
件	jiàn
教室	jiào shì
介绍	jiè shào
姐姐	jiě jie
近	jìn
进	jìn
就	jiù
觉得	jué de
咖啡	kā fēi
开始	kāi shǐ
考试	kǎo shì
可能	kě néng
可以	kě yǐ
课	kè
快	kuài
快乐	kuài lè
累	lěi
离	chī
两	liǎng
路	Lù
旅游	lǚ yóu
卖	mài
慢	màn
忙	máng
每	měi
妹妹	mèi mei
门	Mén
男人	nán rén
您	nín
牛奶	niú nǎi
女人	nǚ rén
旁边	páng biān
跑步	pǎo bù
票	piào
妻子	qī zǐ
起床	qǐ chuáng
千	qiān
晴	qíng
去年	qù nián
让	ràng
上班	shàng bān
身体	shēn tǐ
生病	shēng bìng
生日	shēng rì
时间	shí jiān
事情	shì qing
手表	shǒu biǎo
手机	shǒu jī
送	sòng
所以	suǒ yǐ
它	tā
踢	tī
题	Tí
跳舞	tiào wǔ
外	wài
完	wán
玩	wán
晚上	wǎn shang
为	wéi
问	wèn
问题	wèn tí
希望	xī wàng
洗	xǐ
西瓜	xī guā
向	Xiàng
小时	xiǎo shí
笑	xiào
新	Xīn
姓	xìng
休息	xiū xi
雪	Xuě
颜色	yán sè
眼睛	yǎn jing
羊肉	yáng ròu
药	yào
要	yāo
也	Yě
一起	yī qǐ
已经	yǐ jīng
意思	yì si
因为	yīn wèi
阴	Yīn
游泳	yóu yǒng
右边	yòu bian
鱼	Yú
元	Yuán
远	yuǎn
运动	yùn dòng
再	zài
早上	zǎo shang
张	Zhāng
长	cháng
丈夫	zhàng fu
找	zhǎo
着	zhāo
真	zhēn
正在	zhèng zài
知道	zhī dào
准备	zhǔn bèi
自行车	zì xíng chē
走	zǒu
最	zuì
左边	zuǒ bian
''';

const hsk3Str = '''
阿姨	ā yí
啊	ā
矮	ǎi
爱好	ài hào
安静	ān jìng
把	bǎ
班	Bān
搬	bān
办法	bàn fǎ
办公室	bàn gōng shì
半	bàn
帮忙	bāng máng
包	Bāo
饱	bǎo
北方	běi fāng
被	bèi
鼻子	bí zi
比较	bǐ jiào
比赛	bǐ sài
必须	bì xū
变化	biàn huà
表示	biǎo shì
表演	biǎo yǎn
别人	bié ren
宾馆	bīn guǎn
冰箱	bīng xiāng
才	cái
菜单	cài dān
参加	cān jiā
草	cǎo
层	céng
差	chā
超市	chāo shì
衬衫	chèn shān
成绩	chéng jì
城市	chéng shì
迟到	chí dào
出现	chū xiàn
除了	chú le
厨房	chú fáng
春	Chūn
词语	cí yǔ
聪明	cōng ming
打扫	dǎ sǎo
打算	dǎ suàn
带	dài
担心	dān xīn
蛋糕	dàn gāo
当然	dāng rán
地	de
地方	dì fāng
地铁	dì tiě
地图	dì tú
灯	dēng
低	dī
电梯	diàn tī
电子	diàn zǐ
东	Dōng
冬	dōng
动物	dòng wù
短	duǎn
段	Duàn
锻炼	duàn liàn
多么	duō me
饿	è
而且	ér qiě
耳朵	ěr duo
发烧	fā shāo
发现	fā xiàn
方便	fāng biàn
放	fàng
放心	fàng xīn
分	fēn
附近	fù jìn
复习	fù xí
敢	gǎn
感冒	gǎn mào
干净	gān jìng
刚才	gāng cái
根据	gēn jù
跟	gēn
更	gēng
公园	gōng yuán
故事	gù shì
刮	guā
关	Guān
关系	guān xi
关心	guān xīn
关于	guān yú
国家	guó jiā
果汁	guǒ zhī
过去	guò qù
还是	hái shi
害怕	hài pà
河	hé
黑板	hēi bǎn
护照	hù zhào
花	Huā
花园	huā yuán
画	huà
坏	huài
环境	huán jìng
换	huàn
黄	Huáng
会议	huì yì
或者	huò zhě
机会	jī huì
极	jí
几乎	jī hū
记得	jì de
季节	jì jié
检查	jiǎn chá
简单	jiǎn dān
见面	jiàn miàn
健康	jiàn kāng
讲	jiǎng
角	Jué
脚	jiǎo
教	Jiào
接	jiē
街道	jiē dào
节目	jié mù
节日	jié rì
结婚	jié hūn
结束	jié shù
解决	jiě jué
借	jiè
经常	jīng cháng
经过	jīng guò
经理	jīng lǐ
久	jiǔ
旧	jiù
举行	jǔ xíng
句子	jù zi
决定	jué dìng
可爱	kě ài
渴	kě
刻	kè
客人	kè rén
空调	kōng tiáo
口	kǒu
哭	kū
裤子	kù zi
筷子	kuài zi
蓝	Lán
老	lǎo
了解	liǎo jiě
离开	lí kāi
礼物	lǐ wù
历史	lì shǐ
脸	liǎn
练习	liàn xí
辆	liàng
邻居	lín jū
楼	Lóu
绿	lǜ
马	Mǎ
马上	mǎ shàng
满意	mǎn yì
帽子	mào zi
米	Mǐ
面包	miàn bāo
面条	miàn tiáo
明白	míng bai
拿	ná
奶奶	nǎi nai
南	Nán
难	nán
难过	nán guò
年级	nián jí
年轻	nián qīng
鸟	diǎo
努力	nǔ lì
爬山	pá shān
盘子	pán zi
胖	pán
啤酒	pí jiǔ
葡萄	pú tao
普通话	pǔ tōng huà
其实	qí shí
其他	qí tā
奇怪	qí guài
骑	jì
铅笔	qiān bǐ
清楚	qīng chu
秋	Qiū
裙子	qún zi
然后	rán hòu
热情	rè qíng
认为	rèn wéi
认真	rèn zhēn
容易	róng yì
如果	rú guǒ
伞	sǎn
上网	shàng wǎng
生气	shēng qì
声音	shēng yīn
使	shǐ
世界	shì jiè
瘦	shòu
叔叔	shū shu
舒服	shū fu
树	shù
数学	shù xué
刷	shuā
双	Shuāng
水平	shuǐ píng
司机	sī jī
虽然	suī rán
太阳	tài yang
糖	táng
特别	tè bié
疼	téng
提高	tí gāo
体育	tǐ yù
甜	tián
条	tiáo
同事	tóng shì
同意	tóng yì
头发	tóu fa
突然	tū rán
图书馆	tú shū guǎn
腿	tuǐ
完成	wán chéng
碗	wǎn
万	mò
忘记	wàng jì
为了	wèi le
为什么	wèi shén me
位	wèi
文化	wén huà
习惯	xí guàn
洗手间	xǐ shǒu jiān
洗澡	xǐ zǎo
西	Xī
夏	Xià
先	xiān
相同	xiāng tóng
相信	xiāng xìn
香蕉	xiāng jiāo
像	xiàng
小心	xiǎo xīn
校长	xiào zhǎng
鞋	xié
新闻	xīn wén
新鲜	xīn xiān
信	xìn
行李箱	xíng li xiāng
兴趣	xìng qù
熊猫	xióng māo
需要	xū yào
选择	xuǎn zé
眼镜	yǎn jìng
要求	yāo qiú
爷爷	yé ye
一般	yī bān
一边	yī biān
一定	yī dìng
一共	yī gòng
一会儿	yī huì r
一样	yī yàng
一直	yī zhí
以后	yǐ hòu
以前	yǐ qián
以为	yǐ wéi
音乐	yīn yuè
银行	yín háng
应该	yīng gāi
影响	yǐng xiǎng
用	yòng
游戏	yóu xì
有名	yǒu míng
又	yòu
遇到	yù dào
愿意	yuàn yì
月亮	yuè liang
越	Yuè
云	yún
站	zhàn
照顾	zhào gu
照片	zhào piàn
照相机	zhào xiàng jī
着急	zháo jí
只	zhǐ
中间	zhōng jiān
终于	zhōng yú
种	zhǒng
重要	zhòng yào
周末	zhōu mò
主要	zhǔ yào
注意	zhù yì
祝	Zhù
字典	zì diǎn
自己	zì jǐ
总是	zǒng shì
最近	zuì jìn
作业	zuò yè
作用	zuò yòng
''';

const hsk4Str = '''
爱情	ài qíng
安排	ān pái
安全	ān quán
按时	àn shí
按照	àn zhào
暗	àn
包括	bāo kuò
保护	bǎo hù
保证	bǎo zhèng
报道	bào dào
报名	bào míng
抱	bào
抱歉	bào qiàn
倍	bèi
本来	běn lái
笨	bèn
笔记本	bǐ jì běn
毕业	bì yè
遍	biàn
标准	biāo zhǔn
表达	biǎo dá
表格	biǎo gé
表扬	biǎo yáng
饼干	bǐng gān
并且	bìng qiě
博士	bó shì
不但	bù dàn
不得不	bù dé bù
不管	bù guǎn
不过	bù guò
不仅	bù jǐn
部分	bù fen
擦	cā
猜	cāi
材料	cái liào
参观	cān guān
差不多	chà bu duō
尝	cháng
场	cháng
超过	chāo guò
吵	chǎo
成功	Chéng gōng
成熟	chéng shú
成为	chéng wéi
诚实	chéng shí
乘坐	chéng zuò
吃惊	chī jīng
抽烟	chōu yān
出差	chū chāi
出发	chū fā
出生	chū shēng
传真	chuán zhēn
窗户	chuāng hu
词典	cí diǎn
从来	cóng lái
粗心	cū xīn
答案	dá àn
打扮	dǎ ban
打扰	dǎ rǎo
打印	dǎ yìn
打折	dǎ zhé
打针	dǎ zhēn
大夫	dà fū
大概	dà gài
大使馆	dà shǐ guǎn
大约	dà yuē
代表	dài biǎo
代替	dài tì
戴	Dài
弹	dàn
当	dāng
当地	dāng dì
当时	dāng shí
刀	Dāo
导游	dǎo yóu
到处	dào chù
到底	dào dǐ
道歉	dào qiàn
地球	dì qiú
地址	dì zhǐ
得意	dé yì
等	děng
底	de
调查	diào chá
掉	diào
丢	diū
动作	dòng zuò
堵车	dǔ chē
肚子	dù zi
断	duàn
对	duì
对话	duì huà
对面	duì miàn
顿	dùn
朵	duǒ
儿童	ér tóng
而	ér
发	fā
发生	fā shēng
发展	fā zhǎn
法律	fǎ lǜ
翻译	fān yì
烦恼	fán nǎo
反对	fǎn duì
反映	fǎn yìng
范围	fàn wéi
方法	fāng fǎ
方面	fāng miàn
方向	fāng xiàng
访问	fǎng wèn
放弃	fàng qì
放暑假	fàng shǔ jià
分之	fēn zhī
份	fèn
丰富	fēng fù
风景	fēng jǐng
否则	fǒu zé
符合	fú hé
父亲	fù qīn
负责	fù zé
复印	fù yìn
复杂	fù zá
富	Fù
改变	gǎi biàn
感动	gǎn dòng
感觉	gǎn jué
感情	gǎn qíng
感谢	gǎn xiè
干	Gān
干杯	gān bēi
干燥	gān zào
刚刚	gāng gang
高级	gāo jí
个子	gè zi
各	gè
工具	gōng jù
工资	gōng zī
公里	gōng lǐ
共同	gòng tóng
购物	gòu wù
够	gòu
估计	gū jì
孤单	gū dān
鼓励	gǔ lì
鼓掌	gǔ zhǎng
故意	gù yì
顾客	gù kè
挂	guà
关键	guān jiàn
观众	guān zhòng
管理	guǎn lǐ
光	guāng
广播	guǎng bō
广告	guǎng gào
逛	guàng
规定	guī dìng
国际	guó jì
果然	guǒ rán
过	Guō
过程	guò chéng
咳嗽	ké sou
海洋	hǎi yáng
害羞	hài xiū
寒假	hán jià
汗	hán
航班	háng bān
好处	hǎo chǔ
好像	hǎo xiàng
号码	hào mǎ
合格	hé gé
合适	hé shì
盒子	hé zi
猴子	hóu zi
后悔	hòu huǐ
后来	hòu lái
厚	hòu
忽然	hū rán
互相	hù xiāng
护士	hù shi
怀疑	huái yí
回忆	huí yì
活动	huó dòng
活泼	huó po
火	Huǒ
获得	huò dé
积极	jī jí
积累	jī lěi
基础	jī chǔ
激动	jī dòng
及时	jí shí
即使	jí shǐ
极其	jí qí
集合	jí hé
计划	jì huà
记者	jì zhě
技术	jì shù
既然	jì rán
继续	jì xù
寄	jì
加班	jiā bān
加油站	jiā yóu zhàn
家具	jiā jù
假	gēi
价格	jià gé
坚持	jiān chí
减肥	jiǎn féi
减少	jiǎn shǎo
将来	jiāng lái
奖金	jiǎng jīn
降低	jiàng dī
交	jiāo
交流	jiāo liú
交通	jiāo tōng
骄傲	jiāo ào
饺子	jiǎo zi
教授	jiào shòu
教育	jiào yù
接受	jiē shòu
节约	jié yuē
结果	jiē guǒ
解释	jiě shì
尽管	jǐn guǎn
紧张	jǐn zhāng
进行	jìn xíng
禁止	jìn zhǐ
京剧	Jīng jù
经济	jīng jì
经历	jīng lì
经验	jīng yàn
精彩	jīng cǎi
精神	jīng shén
警察	jǐng chá
竞争	jìng zhēng
竟然	jìng rán
镜子	jìng zi
究竟	jiū jìng
举办	jǔ bàn
拒绝	jù jué
距离	jù lí
开玩笑	kāi wán xiào
看法	kàn fǎ
考虑	kǎo lǜ
科学	kē xué
棵	kē
可怜	kě lián
可是	kě shì
可惜	kě xī
肯定	kěn dìng
空气	kōng qì
恐怕	kǒng pà
苦	kǔ
宽	Kuān
困	kùn
困难	kùn nan
扩大	kuò dà
垃圾桶	lā jī tǒng
拉	lā
辣	là
来不及	lái bu jí
来得及	lái de jí
懒	lǎn
浪费	làng fèi
浪漫	làng màn
老虎	lǎo hǔ
冷静	lěng jìng
礼貌	lǐ mào
理发	lǐ fà
理解	lǐ jiě
理想	lǐ xiǎng
力气	lì qi
厉害	lì hai
例如	lì rú
俩	liǎ
连	Lián
联系	lián xì
凉快	liáng kuai
亮	liàng
聊天	liáo tiān
另外	lìng wài
流泪	liú lèi
流利	liú lì
流行	liú xíng
留	liú
留学	liú xué
律师	lǜ shī
乱	luàn
麻烦	má fan
马虎	mǎ hu
满	Mǎn
毛巾	máo jīn
美丽	měi lì
梦	mèng
密码	mì mǎ
免费	miǎn fèi
民族	mín zú
母亲	mǔ qīn
目的	mù dì
耐心	nài xīn
难道	nán dào
难受	nán shòu
内	nèi
内容	nèi róng
能力	néng lì
年龄	nián líng
农村	nóng cūn
弄	lòng
暖和	nuǎn huo
偶尔	ǒu ěr
排列	pái liè
判断	pàn duàn
陪	péi
批评	pī píng
皮肤	pí fū
脾气	pí qi
篇	piān
骗	piàn
乒乓球	pīng pāng qiú
平时	píng shí
瓶子	píng zi
破	pò
普遍	pǔ biàn
其次	qí cì
其中	qí zhōng
起飞	qǐ fēi
起来	qǐ lai
气候	qì hòu
千万	qiān wàn
签证	qiān zhèng
墙	qiáng
敲	qiāo
桥	qiáo
巧克力	qiǎo kè lì
亲戚	qīn qi
轻	qīng
轻松	qīng sōng
情况	qíng kuàng
请假	qǐng jià
请客	qǐng kè
穷	qióng
区别	qū bié
取	qǔ
全部	quán bù
缺点	quē diǎn
缺少	quē shǎo
却	què
确实	què shí
群	qún
然而	rán ér
热闹	rè nao
人民币	rén mín bì
任何	rèn hé
任务	rèn wu
扔	rēng
仍然	réng rán
日记	rì jì
入口	rù kǒu
软	ruǎn
散步	sàn bù
森林	sēn lín
沙发	shā fā
伤心	shāng xīn
商量	shāng liang
稍微	shāo wēi
社会	shè huì
申请	shēn qǐng
深	shēn
甚至	shèn zhì
生活	shēng huó
生命	shēng mìng
省	shěng
剩	shèng
失败	shī bài
失望	shī wàng
师傅	shī fu
狮子	Shī zǐ
湿润	shī rùn
十分	shí fēn
实际	shí jì
实在	shí zài
食品	shí pǐn
使用	shǐ yòng
世纪	shì jì
市场	shì chǎng
试	shì
适合	shì hé
适应	shì yìng
收	shōu
收入	shōu rù
收拾	shōu shi
首都	shǒu dū
首先	shǒu xiān
受不了	shòu bù liǎo
受到	shòu dào
售货员	shòu huò yuán
输	shū
熟悉	shú xī
数量	shù liàng
数字	shù zì
帅	Shuài
顺便	shùn biàn
顺利	shùn lì
顺序	shùn xù
说明	shuō míng
硕士	shuò shì
死	sǐ
速度	sù dù
塑料袋	sù liào dài
酸	suān
算	suàn
随便	suí biàn
随着	suí zhe
孙子	Sūn zǐ
所有	suǒ yǒu
台	Tái
抬	tái
态度	tài du
谈	Tán
汤	Tāng
躺	tǎng
趟	tāng
讨论	tǎo lùn
讨厌	tǎo yàn
特点	tè diǎn
提供	tí gōng
提前	tí qián
提醒	tí xǐng
填空	tián kòng
条件	tiáo jiàn
停止	tíng zhǐ
挺	tǐng
通过	tōng guò
通知	tōng zhī
同情	tóng qíng
推	tuī
推迟	tuī chí
脱	tuō
袜子	wà zi
完全	wán quán
网球	wǎng qiú
网站	wǎng zhàn
往	wǎng
往往	wǎng wǎng
危险	wēi xiǎn
味道	wèi dao
温度	wēn dù
文章	wén zhāng
握手	wò shǒu
污染	wū rǎn
无	wú
无聊	wú liáo
无论	wú lùn
误会	wù huì
吸引	xī yǐn
洗衣机	xǐ yī jī
西红柿	xī hóng shì
咸	Xián
现代	Xiàn dài
限制	xiàn zhì
羡慕	xiàn mù
相反	xiāng fǎn
香	xiāng
详细	xiáng xì
响	xiǎng
消息	xiāo xi
小说	xiǎo shuō
效果	xiào guǒ
笑话	xiào hua
心情	xīn qíng
辛苦	xīn kǔ
信任	xìn rèn
信心	xìn xīn
信用卡	xìn yòng kǎ
行	háng
醒	xǐng
兴奋	xīng fèn
幸福	xìng fú
性别	xìng bié
性格	xìng gé
修	Xiū
许多	xǔ duō
血	xuè
压力	yā lì
牙膏	yá gāo
亚洲	Yà zhōu
呀	ya
严格	yán gé
严重	yán zhòng
研究生	yán jiū shēng
盐	yán
演出	yǎn chū
演员	yǎn yuán
阳光	yáng guāng
养成	yǎng chéng
样子	yàng zi
邀请	yāo qǐng
钥匙	yào shi
也许	yě xǔ
叶子	yè zi
页	xié
一切	yī qiè
以	Yǐ
亿	yì
艺术	yì shù
意见	yì jiàn
因此	yīn cǐ
引起	yǐn qǐ
饮料	yǐn liào
印象	yìn xiàng
赢	yíng
硬	yìng
永远	yǒng yuǎn
勇敢	yǒng gǎn
优点	yōu diǎn
优秀	yōu xiù
幽默	yōu mò
尤其	yóu qí
由	yóu
由于	yóu yú
有趣	yǒu qù
友好	Yǒu hǎo
友谊	yǒu yì
于是	yú shì
愉快	yú kuài
与	yú
羽毛球	yǔ máo qiú
语法	yǔ fǎ
语言	yǔ yán
预习	yù xí
原来	yuán lái
原谅	yuán liàng
原因	yuán yīn
圆	yuán
约会	yuē huì
阅读	yuè dú
允许	yǔn xǔ
杂志	zá zhì
咱们	zán men
暂时	zàn shí
脏	zàng
责任	zé rèn
增加	zēng jiā
增长	zēng zhǎng
窄	zhǎi
长城	Cháng chéng
长江	Cháng Jiāng
招聘	zhāo pìn
著名	zhù míng
真正	zhēn zhèng
整理	zhěng lǐ
整齐	zhěng qí
正常	zhèng cháng
正好	zhèng hǎo
正确	zhèng què
正式	zhèng shì
证明	zhèng míng
之	zhī
支持	zhī chí
知识	zhī shi
直接	zhí jiē
值得	zhí de
职业	zhí yè
植物	zhí wù
只好	zhǐ hǎo
只要	zhǐ yào
指	zhǐ
至少	zhì shǎo
制造	zhì zào
质量	zhì liàng
中文	Zhōng wén
重点	chóng diǎn
重视	zhòng shì
重新	chóng xīn
周围	zhōu wéi
猪	zhū
逐渐	zhú jiàn
主动	zhǔ dòng
主意	zhǔ yi
祝贺	zhù hè
专门	zhuān mén
专业	zhuān yè
赚	zhuàn
撞	zhuàng
准确	zhǔn què
准时	zhǔn shí
仔细	zǐ xì
自然	zì rán
总结	zǒng jié
租	zū
组成	zǔ chéng
组织	zǔ zhī
嘴	zuǐ
最好	zuì hǎo
最后	zuì hòu
尊重	zūn zhòng
作者	zuò zhě
座	zuò
座位	zuò wèi
做生意	zuò shēng yì
''';

/* the four levels in order */
const hskLevelStrs = [hsk1Str, hsk2Str, hsk3Str, hsk4Str];

/* the words of one level ( 1 to 4 ), parsed once per call site */
List<HskWord> hskWords(int level) {
  final out = <HskWord>[];
  for (final line in hskLevelStrs[level - 1].split('\n')) {
    if (line.isEmpty) continue;
    final t = line.indexOf('\t');
    out.add(HskWord(line.substring(0, t), line.substring(t + 1)));
  }
  return out;
}

