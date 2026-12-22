from pathlib import Path
import sys, json, hashlib
from copy import deepcopy
sys.stdout.reconfigure(encoding='utf-8')
from docx import Document
from docx.shared import Pt
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn

ROOT=Path(r'D:\study\毕业设计')
TMP=ROOT/'tmp/taskbook'
OUT=ROOT/'output/任务书'
template=TMP/'任务书原始模板.docx'
d=Document(template)
t=d.tables[0]
codes=['3.1','3.3','4.1','4.3','5.1','6.2','10.1','10.2','10.3','12.1']
tasks=[
 ('文献调研与方案论证','调研低轨卫星上行时频异步、多用户MIMO接收及神经接收机相关研究，分析问题来源、已有方法与适用条件，形成文献综述和总体技术方案。',['3.1','4.1','5.1','10.2','12.1']),
 ('完整数字基带链路建模与平台实现','搭建从发送比特、OFDM波形生成、卫星多用户信道传播，到接收同步、粗补偿和频域观测的完整链路级仿真平台，完成模块验证并形成可复现的数据生成流程。',['3.3','4.1','4.3']),
 ('多用户软输出神经接收机设计与实现','借鉴已有神经接收机，研究时频异步及同频干扰条件下的特征提取和用户信息交互方法，探索初始信道估计辅助输入，实现由接收观测到各目标用户软比特的联合接收。',['3.1','3.3','4.1','10.1']),
 ('对比评估与成果总结','实现有代表性的传统及神经接收基线，开展对比、消融和鲁棒性实验，分析性能与复杂度取舍，完成论文、程序说明和非技术因素影响评估，并进行汇报与答辩。',['4.3','6.2','10.1','10.3','12.1'])
]
contents=[
 ('内容一　文献调研与方案论证',[
 '围绕低轨卫星上行多用户MIMO场景，学习CP-OFDM、阵列信道、定时与频率同步、多用户检测及软信息处理等基础知识。重点区分用户间残余定时偏差、载波频偏、多径时延扩展与多普勒扩展，梳理同频用户及邻波束干扰的建模方法。调研神经接收机及传统异步处理方法，比较其观测信息、模型假设、输出和计算开销，确定研究范围、基线与评价口径。',
 '3.1：通过比较现有方法及卫星应用需求提出针对性设计思路，考虑系统可靠性、资源约束与应用环境等因素。',
 '4.1：明确异步与干扰对接收性能的影响，论证研究目标、关键问题和技术路线。',
 '5.1：使用学术检索工具查阅并整理相关文献，建立可追溯的文献记录。',
 '10.2：阅读英文论文与技术资料，准确理解并表达专业术语和研究结论，开展外文资料交流。',
 '12.1：自主补充通信与机器学习知识，记录学习问题与解决过程。']),
 ('内容二　完整数字基带链路建模与平台实现',[
 '建立单星上行、多天线接收、多个目标用户共享时频资源的仿真场景，并引入具有明确空间响应的同频干扰用户。实现比特生成、星座映射、同步序列与导频配置、IFFT、CP插入和连续帧生成；结合卫星及用户的位置和运动设置传播时延、多普勒、多径、阵列响应与噪声。实现基于可获取先验和接收信号的定时调整、帧定位及粗频偏补偿，使残余异步由链路及补偿误差共同形成。完成去CP、FFT及导频辅助初始信道估计，为不同接收算法提供一致的输入。',
 '以CP保护范围内的残余定时偏差为基本情形，跨CP干扰作为可选扩展。用户规模、导频结构、调制方式及信道参数根据文献依据、算力条件和阶段验证结果确定。系统研究范围不包含信道编码译码。',
 '3.3：综合帧结构、同步流程、阵列配置和计算资源完成模块划分、接口设计与系统集成。',
 '4.1：依据物理传播及OFDM原理建立模型，设计理想同步、单用户及无干扰等验证情形。',
 '4.3：记录补偿前后的时频偏差、同步情况及信号观测，分析模型和模块输出的一致性。']),
 ('内容三　多用户软输出神经接收机设计与实现',[
 '以各接收天线FFT后的复数时频栅格、目标用户已知导频符号及其时频位置为基本输入，以各目标用户数据比特的对数似然比为输出。参考时频卷积、用户间消息传递或其他适用结构，研究时频与空间信息融合及异步干扰下的用户分离方法。探索将实际导频观测得到的初始信道估计作为辅助输入，比较其对接收性能和训练过程的影响。',
 '构建与仿真链路一致的训练、验证及测试数据，使用适合软比特学习的损失函数完成训练和调试。真实信道及真实偏差仅用于模型核验、误差分析或理想参考，不作为实际接收方案的额外输入。具体网络及改进模块经文献论证和实验确定。',
 '3.1：针对卫星异步和多用户干扰特征提出可检验的改进思路，明确其与已有结构的联系及差异。',
 '3.3：完成输入输出组织、辅助信息融合、网络实现与链路接口联调，并考虑推理资源约束。',
 '4.1：将研究问题转化为可验证的设计假设，制定训练策略和模块验证方案。',
 '10.1：通过阶段研讨和演示解释方案及实现问题，交流设计取舍并据反馈修订。']),
 ('内容四　对比评估与成果总结',[
 '在相同发送帧、信道、噪声和接收前处理条件下，对比常规信道估计与逐子载波检测、具有代表性的异步感知传统接收方法，以及在同类异步数据上训练的已有神经接收架构。开展有无初始信道估计辅助、不同异步程度、用户数及干扰强度等对照实验，分析各方法的适用条件。',
 '以未编码误比特率为主要指标，结合软比特质量、频谱效率、吞吐量及时间和空间复杂度进行评价。频谱效率可采用基于软信息的可达信息率并计入导频和CP开销；吞吐量按明确的处理口径报告，例如固定硬件上的接收处理吞吐量，不将其直接等同于实测编码链路有效吞吐量。记录推理时延、运算量、参数规模及内存开销，并分析同步和初始估计误差与最终性能的关系。',
 '整理源代码、参数配置、实验记录、图表和运行说明，完成毕业论文与答辩材料。按学院要求设置非技术因素影响评估附录，分析通信服务可及性、可靠性、数据隐私、频谱使用规范、软件知识产权及计算能耗等影响。',
 '4.3：规范记录和解释实验数据，结合重复试验、对照与消融得到有依据的结论，报告局限性。',
 '6.2：评价所设计方案对社会、健康、安全、法律、文化和环境等因素的影响及实施责任。',
 '10.1：面向相关专业人员及非专业听众说明场景、技术价值与适用边界。',
 '10.3：撰写技术报告和论文，制作演示材料，完成清晰的口头陈述与问题回应。',
 '12.1：依据实验问题自主查阅资料、修订方法，总结可复用的学习和工程实践经验。'])
]
refs=[
 ('You L, Li K X, Wang J, et al. Massive MIMO Transmission for LEO Satellite Communications[J]. IEEE Journal on Selected Areas in Communications, 2020, 38(8): 1851-1865.','10.1109/JSAC.2020.3000803'),
 ('Zuo Y, Yue M, Zhang M, et al. OFDM-Based Massive Connectivity for LEO Satellite Internet of Things[J]. IEEE Transactions on Wireless Communications, 2023, 22(11): 8244-8258.','10.1109/TWC.2023.3261362'),
 ('Li K X, Gao X, Xia X G. Channel Estimation for LEO Satellite Massive MIMO OFDM Communications[J]. IEEE Transactions on Wireless Communications, 2023, 22(11): 7537-7550.','10.1109/TWC.2023.3252895'),
 ('Cammerer S, Aït Aoudia F, Hoydis J, et al. A Neural Receiver for 5G NR Multi-user MIMO[C]//2023 IEEE Globecom Workshops. 2023.','10.1109/GCWkshps58843.2023.10464486'),
 ('Jayawardena C, Nikitopoulos K. Joint Frequency Offset Compensation and Detection for Multi-User MIMO-OFDM Systems with Frequency Asynchronous User Access[C]//ICC 2023 - IEEE International Conference on Communications. 2023: 529-534.','10.1109/ICC45041.2023.10278608'),
 ('Aït Aoudia F, Hoydis J. End-to-End Learning for OFDM: From Neural Receivers to Pilotless Communication[J]. IEEE Transactions on Wireless Communications, 2022, 21(2): 1049-1063.','10.1109/TWC.2021.3101364'),
 ('Honkala M, Korpi D, Huttunen J M J. DeepRx: Fully Convolutional Deep Learning Receiver[J]. IEEE Transactions on Wireless Communications, 2021, 20(6): 3925-3940.','10.1109/TWC.2021.3054520'),
 ('Shlezinger N, Fu R, Eldar Y C. DeepSIC: Deep Soft Interference Cancellation for Multiuser MIMO Detection[J]. IEEE Transactions on Wireless Communications, 2021, 20(2): 1349-1362.','10.1109/TWC.2020.3032663'),
 ('Kosasih A, Onasis V, Miloslavskaya V, et al. Graph Neural Network Aided MU-MIMO Detectors[J]. IEEE Journal on Selected Areas in Communications, 2022, 40(9): 2540-2555.','10.1109/JSAC.2022.3191344'),
 ('Shen B, Wu Y, Zhang W, et al. LEO Satellite-Enabled Random Access With Large Differential Delay and Doppler Shift[J]. IEEE Transactions on Wireless Communications, 2025, 24(4): 2876-2893.','10.1109/TWC.2025.3525738'),
 ('van de Beek J J, Börjesson P O, Boucheret M L, et al. A Time and Frequency Synchronization Scheme for Multiuser OFDM[J]. IEEE Journal on Selected Areas in Communications, 1999, 17(11): 1900-1914.','10.1109/49.806820'),
 ('Martínez A, Guillén i Fàbregas A, Caire G, et al. Bit-Interleaved Coded Modulation Revisited: A Mismatched Decoding Perspective[J]. IEEE Transactions on Information Theory, 2009, 55(6): 2756-2765.','10.1109/TIT.2009.2018177')
]
stages=[
 ('第一阶段（2026.12.7—2026.12.18）','完成重点文献调研与方案论证，明确场景、研究问题、系统边界和评价指标，形成总体方案及开题报告初稿。'),
 ('第二阶段（2026.12.21—2026.12.31）','完成开题报告及导师审核；确定帧结构、信道与同步模块接口，搭建基础OFDM发送与接收链路。'),
 ('第三阶段（2027.1.4—2027.1.15）','实现多用户、多天线时域信道及同频干扰，加入传播时延和多普勒，完成理想条件与模块一致性验证。'),
 ('第四阶段（2027.3.1—2027.3.12）','完善发送预补偿、接收粗同步及初始信道估计，实现基础传统接收机，形成可复现数据生成与测试流程。'),
 ('第五阶段（2027.3.15—2027.3.26）','实现参考神经接收架构并开展异步场景训练，完成初步对比、问题分析和中期检查材料及相应检查。'),
 ('第六阶段（2027.3.29—2027.4.9）','完成拟议网络及初始信道估计辅助输入方案的设计、实现和联调，完善异步感知传统对照方法。'),
 ('第七阶段（2027.4.12—2027.4.23）','完成主要性能实验及辅助信息、关键模块消融，分析时频异步和干扰强度的影响，整理结果并撰写论文。'),
 ('第八阶段（2027.4.26—2027.5.7）','完成复杂度和鲁棒性评估、主要图表及论文完整初稿，提交导师审阅并按学院安排参加内审。'),
 ('第九阶段（2027.5.10—2027.5.21）','根据内审意见完成论文及系统修改，完成规定的查重和答辩前材料，整理非技术因素评估与程序说明，准备答辩。'),
 ('第十阶段（2027.5.24—2027.6.4）','在学院规定的春季学期第12—13周内完成答辩，按意见修改论文和程序材料，配合抽审及成绩评定。'),
 ('第十一阶段（2027.6.7—2027.6.18）','在春季学期第15周内完成终稿格式审核及签字材料提交，第16周完成程序、数据、过程文档和论文的归档整理。')
]

def font(run,size=12,bold=False):
 run.font.name='Times New Roman';run.font.size=Pt(size);run.font.bold=bold
 run.font.color.rgb=__import__('docx').shared.RGBColor(0,0,0)
 rf=run._element.get_or_add_rPr(); fs=rf.find(qn('w:rFonts'))
 if fs is None:fs=OxmlElement('w:rFonts');rf.insert(0,fs)
 fs.set(qn('w:eastAsia'),'宋体')

def fill(cell,items,size=12):
 cell.text=''
 for i,item in enumerate(items):
  p=cell.paragraphs[0] if i==0 else cell.add_paragraph()
  text,bold=item if isinstance(item,tuple) else (item,False)
  p.paragraph_format.space_before=Pt(0)
  p.paragraph_format.space_after=Pt(4)
  p.paragraph_format.line_spacing=1.15
  p.paragraph_format.keep_with_next=bold
  p.paragraph_format.keep_together=True
  p.paragraph_format.page_break_before=False
  snap=OxmlElement('w:snapToGrid');snap.set(qn('w:val'),'0');p._p.get_or_add_pPr().append(snap)
  font(p.add_run(text),size,bold)
 cell.vertical_alignment=WD_CELL_VERTICAL_ALIGNMENT.CENTER

fill(t.cell(0,1),['信息与通信工程学院'])
fill(t.cell(0,6),['通信工程'])
for row,col in [(1,1),(1,4),(1,7),(2,1),(2,4),(2,7)]:fill(t.cell(row,col),['待填写'])
fill(t.cell(3,1),['（中文）面向低轨卫星上行时频异步的多用户MIMO神经接收机设计'])
fill(t.cell(4,1),['（英文）Neural Receiver Design for Time- and Frequency-Asynchronous Multiuser MIMO Uplinks in LEO Satellite Communications'])
fill(t.cell(5,1),['工程实践类□　研究设计类☑　理论分析类□　其他□'])
fill(t.cell(6,1),['题目是否来源于科研项目　是□　否□（待指导教师确认）'])
fill(t.cell(7,1),['科研项目名称：待指导教师确认；不适用时留空'])
fill(t.cell(8,1),['科研项目负责人：待指导教师确认；不适用时留空'])
items=[('主要任务及目标',True)]
for i,(name,desc,supported) in enumerate(tasks,1):
 items.append((f'任务{i}　{name}',True));items.append(desc)
 items.append('支撑指标点：'+'；'.join(('☑' if c in supported else '□')+c for c in codes))
fill(t.cell(9,0),items)
items=[('主要内容',True)]
for title,ps in contents:
 items.append((title,True));items+=ps
fill(t.cell(10,0),items)
items=[('主要参考文献',True)]
for i,(ref,doi) in enumerate(refs,1):items.append(f'[{i}] {ref} DOI: {doi}.')
fill(t.cell(11,0),items,11)
items=[('进度安排',True)]
for title,desc in stages:items.extend([(title,True),desc])
fill(t.cell(12,0),items)
fill(t.cell(13,2),['']);fill(t.cell(13,5),['年　月　日'])

# Retain the source form geometry and black grid; allow long content to flow across pages.
for row in t.rows:
 for el in list(row._tr.trPr) if row._tr.trPr is not None else []:
  if el.tag in [qn('w:trHeight'),qn('w:cantSplit')]:row._tr.trPr.remove(el)
 cs=OxmlElement('w:cantSplit');cs.set(qn('w:val'),'0');row._tr.get_or_add_trPr().append(cs)
for p in d.paragraphs[:2]:
 p.alignment=WD_ALIGN_PARAGRAPH.CENTER
 for r in p.runs:font(r,16,True)
for e in t._tbl.iter(qn('w:tc')):
 pr=e.find(qn('w:tcPr'))
 mar=OxmlElement('w:tcMar')
 for side in ['top','bottom','left','right']:
  z=OxmlElement('w:'+side);z.set(qn('w:w'),'70');z.set(qn('w:type'),'dxa');mar.append(z)
 pr.append(mar)
 # Honor source table borders, not a generic table style.
for row in t.rows[:9]:
 for cell in row.cells:
  for p in cell.paragraphs:p.paragraph_format.space_after=Pt(0)
t.cell(12,0).paragraphs[-1].paragraph_format.keep_with_next=True

# Break long merged fields into visually continuous paragraph rows so Word
# can paginate the form without moving a whole field to a new page.
for row in list(t.rows)[9:13]:
 tc=row.cells[0]._tc
 paras=list(tc.findall(qn('w:p')))
 for j,para in enumerate(paras):
  tr=deepcopy(row._tr)
  cell=tr.find(qn('w:tc'))
  for child in list(cell):
   if child.tag!=qn('w:tcPr'):cell.remove(child)
  cell.append(deepcopy(para))
  pr=cell.find(qn('w:tcPr'))
  old=pr.find(qn('w:tcBorders'))
  if old is not None:pr.remove(old)
  borders=OxmlElement('w:tcBorders')
  for side in ['top','bottom','left','right']:
   edge=OxmlElement('w:'+side)
   visible=side in ['left','right'] or (side=='top' and j==0) or (side=='bottom' and j==len(paras)-1)
   edge.set(qn('w:val'),'single' if visible else 'nil')
   edge.set(qn('w:sz'),'8');edge.set(qn('w:color'),'000000')
   borders.append(edge)
  pr.append(borders)
  # Spacing belongs to the paragraph; extra row padding would accumulate.
  mar=pr.find(qn('w:tcMar'))
  for side in ['top','bottom']:
   mar.find(qn('w:'+side)).set(qn('w:w'),'0')
  row._tr.addprevious(tr)
 row._tr.getparent().remove(row._tr)

output=OUT/'本科毕业设计任务书_神经接收机_审阅稿.docx'
d.save(output)
Path(TMP/'content.json').write_text(json.dumps({'tasks':tasks,'contents':contents,'references':refs,'schedule':stages},ensure_ascii=False,indent=2),encoding='utf-8')
print(output)
print('指标覆盖',sorted(set(c for _,_,cc in tasks for c in cc)))
print('参考文献',len(refs))
