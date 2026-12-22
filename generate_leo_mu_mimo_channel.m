% LEO双用户数据集：每样本1 ms，28符号，144有效子载波
% 卫星8×8单极化UPA；每用户1×2单极化ULA
% ====================================================================
% 第一部分  可配置参数与时频网格
% ====================================================================
if ~exist('num_scenes','var'), num_scenes = 10; end % 可设置10000；运行前可覆盖
if ~exist('output_dir','var'), output_dir = 'D:\zlw\bupt\session1\1112\dataset_1ms_144sc'; end
scenes_per_file = 10;                         % 每个分片最多10个样本
base_seed = 4;                               % 独立样本采用可复现种子
% · 绘图配置：索引均从1开始；只绘制选定样本
if ~exist('enable_plots','var'), enable_plots=true; end
if ~exist('plot_scene','var'), plot_scene=1; end
if ~exist('plot_visible','var'), plot_visible='on'; end
plot_user=1; plot_rx=1; plot_tx=1;
service_radius_m = 50000;                    % 候选服务区半径
min_user_separation_m = 0;                   % 两用户最小水平间距
min_elevation_deg = 30;                      % 最低仰角
max_beam_loss_dB = 3;                        % 相对中心参考波束增益下降上限
addpath(genpath('D:\software\satellite_channel_generate\QuaDriGa_2023.12.13_v2.8.1-0\quadriga_src'));
if ~exist(output_dir,'dir'), mkdir(output_dir); end
fc = 2e9; c0 = 299792458; lambda = c0/fc;
nfft = 256; scs = 30e3; fs = nfft*scs;
num_subcarriers = 144;                     % 12 RB，含DC
cp = repmat([22,repmat(18,1,13)],1,2);       % 两时隙Normal CP
symbol_start = [0,cumsum(nfft+cp(1:end-1))];
symbol_times_s = (symbol_start+cp+nfft/2)/fs;
frequencies_Hz = (-num_subcarriers/2:num_subcarriers/2-1)*scs;
assert(sum(nfft+cp)/fs == 0.001);
% · 在密集时间网格生成连续信道，补偿后插值至符号中心
t_dense = linspace(0,0.001,401);             % 2.5微秒间隔，解析卫星运动相位
sat = qd_satellite('custom',qd_satellite.R_e+600,0,63.4,-28.8,44.55,0);
st = sat.init_tracks([-5,38.85],t_dense);
st.orientation = repmat([0;-pi/2;0],1,numel(t_dense));
sat_pos = st.initial_position + st.positions;
tx = qd_arrayant('3gpp-3d',8,8,fc,1,0,0.5);
tx.coupling = eye(64);
rx = qd_arrayant('omni'); rx.copy_element(1,2);
rx.center_frequency = fc;
rx.element_position = [0,0;-lambda/4,lambda/4;0,0];
rx.coupling = eye(2);
config = struct('num_scenes',num_scenes,'base_seed',base_seed, ...
    'fc',fc,'nfft',nfft,'num_subcarriers',num_subcarriers,'scs',scs,'fs',fs,'cp',cp, ...
    'service_radius_m',service_radius_m,'min_user_separation_m',min_user_separation_m, ...
    'min_elevation_deg',min_elevation_deg,'max_beam_loss_dB',max_beam_loss_dB, ...
    'dimension_order','scene,user,rx,tx,symbol,subcarrier', ...
    'scenario','QuaDRiGa_NTN_Rural_LOS','normalization','none');
config_file=fullfile(output_dir,'configuration.mat');
if exist(config_file,'file')
    previous=load(config_file,'config');
    old=rmfield(previous.config,'num_scenes'); current=rmfield(config,'num_scenes');
    assert(isequaln(old,current),'配置已改变，请使用新的输出目录');
end
save(config_file,'config','symbol_times_s','frequencies_Hz','t_dense','sat_pos');
% ====================================================================
% 第二部分  随机双用户、连续信道、理想同步与频域转换
% ====================================================================
for scene = 1:num_scenes
    shard = ceil(scene/scenes_per_file);
    row = mod(scene-1,scenes_per_file)+1;
    filename = fullfile(output_dir,sprintf('H_%05d.mat',shard));
    if exist(filename,'file')
        done = load(filename,'completed');
        if numel(done.completed)>=row && done.completed(row)
            if enable_plots && scene==plot_scene
                saved=matfile(filename); md=saved.metadata(1,row);
                hs=saved.H(row,1:2,1:2,1:64,1:28,1:num_subcarriers);
                plot_leo_scene(reshape(hs,2,2,64,28,num_subcarriers),md{1},tx,rx,sat_pos, ...
                    symbol_times_s,frequencies_Hz,output_dir,plot_user,plot_rx,plot_tx,plot_visible);
            end
            continue;
        end
    else
        completed = false(1,scenes_per_file);
        save(filename,'completed','-v7.3');
    end
    rng(base_seed+scene,'twister');             % 每场景位置可复现
    users = zeros(3,2);
    for k = 1:2
        accepted = false;
        for attempt = 1:10000
            r = service_radius_m*sqrt(rand); phi = 2*pi*rand;
            p = [r*cos(phi);r*sin(phi);1.5];
            v = p-sat_pos;
            elevation = atan2d(-v(3,:),hypot(v(1,:),v(2,:)));
            % · 向下阵面的方向余弦；均匀加权8×8参考波束
            u = v./sqrt(sum(v.^2,1));
            af1 = mean(exp(1j*pi*(0:7)'*u(1,:)),1);
            af2 = mean(exp(1j*pi*(0:7)'*u(2,:)),1);
            theta = acosd(-u(3,:));
            loss = -20*log10(max(abs(af1.*af2),eps))+12*(theta/65).^2;
            separated = k==1 || norm(p(1:2)-users(1:2,1))>=min_user_separation_m;
            if all(elevation>=min_elevation_deg) && all(loss<=max_beam_loss_dB) && separated
                users(:,k)=p; accepted=true; break;
            end
        end
        assert(accepted,'无法在服务区内采样用户');
    end
    rng(base_seed+100000+scene,'twister');     % 传播参数与位置分别设种子
    sp = qd_simulation_parameters;
    sp.center_frequency=fc; sp.use_absolute_delays=true;
    sp.use_3GPP_baseline=false; sp.show_progress_bars=false;
    l = qd_layout(sp); l.no_tx=1; l.no_rx=2;
    l.tx_track=copy(st); l.tx_array=copy(tx);
    l.rx_position=users;
    for k=1:2
        l.rx_array(1,k)=copy(rx);
        l.rx_track(1,k).positions=zeros(3,numel(t_dense));
        l.rx_track(1,k).orientation=zeros(3,numel(t_dense));
    end
    l.set_scenario('QuaDRiGa_NTN_Rural_LOS');
    ch=l.get_channels;
    H_scene=complex(zeros(2,2,64,28,num_subcarriers,'single'));
    cir=cell(1,2); sync=cell(1,2);
    for k=1:2
        a=ch(k).coeff; tau=ch(k).delay;
        assert(size(a,4)==numel(t_dense),'信道时间轴不匹配');
        distance=sqrt(sum((sat_pos-users(:,k)).^2,1));
        reference_delay=distance/c0;
        % · 消除相对起始时刻的公共载波相位变化，保留初始空间相位
        phase=exp(1j*2*pi*fc*(reference_delay-reference_delay(1)));
        a_sync=a.*reshape(phase,1,1,1,[]);
        tau_sync=tau-reshape(reference_delay,1,1,1,[]);
        aa=interp1(t_dense,reshape(a_sync,[],numel(t_dense)).',symbol_times_s,'linear').';
        tt=interp1(t_dense,reshape(tau_sync,[],numel(t_dense)).',symbol_times_s,'linear').';
        aa=reshape(aa,2,64,[],28); tt=reshape(tt,2,64,[],28);
        for s=1:28
            response=complex(zeros(2,64,num_subcarriers));
            for p=1:size(aa,3)
                response=response+aa(:,:,p,s).*exp(-1j*2*pi*tt(:,:,p,s).*reshape(frequencies_Hz,1,1,[]));
            end
            H_scene(k,:,:,s,:)=reshape(single(response),1,2,64,1,num_subcarriers);
        end
        cir{k}=struct('coeff',aa,'excess_delay_s',tt,'angles',ch(k).par);
        sync{k}=struct('reference_delay_s',reference_delay,'phase_correction',phase);
    end
    assert(all(isfinite(H_scene(:))),'出现非有限信道值');
    % ====================================================================
    % 第三部分  增量保存与断点续跑
    % ====================================================================
    m=matfile(filename,'Writable',true);
    m.H(row,1:2,1:2,1:64,1:28,1:num_subcarriers)=reshape(H_scene,1,2,2,64,28,num_subcarriers);
    metadata=struct('scene',scene,'users_m',users,'cir',{cir},'sync',{sync});
    m.metadata(1,row)={metadata};
    m.completed(1,row)=true;                 % 所有数据写入完成后才标记
    if enable_plots && scene==plot_scene
        plot_leo_scene(H_scene,metadata,tx,rx,sat_pos,symbol_times_s, ...
            frequencies_Hz,output_dir,plot_user,plot_rx,plot_tx,plot_visible);
    end
    fprintf('已完成 %d/%d，分片 %s\n',scene,num_scenes,filename);
end

% ====================================================================
% 第四部分  选定场景的七类图；PNG和FIG均保存
% ====================================================================
function plot_leo_scene(H,md,tx,rx,satpos,t,f,out,k,r,m,visible)
folder=fullfile(out,sprintf('figures_scene_%05d',md.scene));
if ~exist(folder,'dir'), mkdir(folder); end
% · 1、2：局部坐标系单阵元功率方向图，不含阵列波束赋形
ants={tx,rx}; names={'01_tx_pattern','02_rx_pattern'};
for i=1:2
    a=ants{i}; [az,el]=meshgrid(a.azimuth_grid,a.elevation_grid);
    power=abs(a.Fa(:,:,1)).^2+abs(a.Fb(:,:,1)).^2;
    [x,y,z]=sph2cart(az,el,power);
    fig=figure('Visible',visible,'Color','w');
    surf(x,y,z,power,'EdgeColor','none'); axis equal; grid on; colorbar;
    xlabel('Local X'); ylabel('Local Y'); zlabel('Local Z');
    title(sprintf('%s element power pattern (linear)',names{i}),'Interpreter','none');
    view(40,25); save_plot(fig,folder,names{i});
end
% · 3：实际卫星及用户位置，统一使用km
fig=figure('Visible',visible,'Color','w','Position',[80 80 1300 650]);
tl=tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
title(tl,sprintf('LEO downlink geometry | Scene %d',md.scene),'FontSize',18);
nexttile; hold on;
s=satpos(:,1)/1000; u=md.users_m/1000;
colors=[0.90 0.39 0.12;0.10 0.60 0.48];
extent=max(55,max(abs(u(1:2,:)),[],'all')*1.3);
patch([-extent extent extent -extent],[-extent -extent extent extent],[0 0 0 0], ...
    [0.87 0.93 0.95],'FaceAlpha',0.6,'EdgeColor','none');
plot3([s(1) s(1)],[s(2) s(2)],[0 s(3)],':','Color',[0.5 0.55 0.6],'LineWidth',1.3);
scatter3(s(1),s(2),s(3),130,[0.16 0.32 0.56],'s','filled');
text(s(1)+4,s(2),s(3),sprintf(' SAT\n %.1f km altitude',s(3)),'FontSize',11);
for j=1:2
    scatter3(u(1,j),u(2,j),u(3,j),85,colors(j,:),'filled');
    plot3([s(1),u(1,j)],[s(2),u(2,j)],[s(3),u(3,j)],'-','Color',colors(j,:),'LineWidth',1.6);
    text(u(1,j)+3,u(2,j),u(3,j)+10,sprintf('UE%d',j),'Color',colors(j,:));
end
xlabel('East / X (km)'); ylabel('North / Y (km)'); zlabel('Altitude (km)'); grid on;
xlim([-extent extent]); ylim([-extent extent]); zlim([0 s(3)*1.12]);
pbaspect([1 1 1.4]); view(38,22);
title({'Space-to-ground links','Axis display scales differ; coordinates are physical'},'FontSize',12);
nexttile; hold on;
scatter(0,0,90,[0.16 0.32 0.56],'+','LineWidth',2);
text(2,2,'Ground reference','Color',[0.16 0.32 0.56]);
plot(u(1,:),u(2,:),'--','Color',[0.55 0.6 0.65],'LineWidth',1.2);
for j=1:2
    scatter(u(1,j),u(2,j),100,colors(j,:),'filled','MarkerEdgeColor','w');
    offset=2; align='left';
    if u(1,j)>0, offset=-2; align='right'; end
    text(u(1,j)+offset,u(2,j)+3,sprintf('UE%d\n(%.2f, %.2f) km',j,u(1,j),u(2,j)), ...
        'Color',colors(j,:),'FontSize',11,'HorizontalAlignment',align);
end
axis equal; xlim([-extent extent]); ylim([-extent extent]); grid on;
xlabel('East / X (km)'); ylabel('North / Y (km)');
title(sprintf('Ground view | User separation %.2f km',norm(u(1:2,1)-u(1:2,2))));
save_plot(fig,folder,'03_geometry');
% · 8：卫星初始时刻的参考波束俯视图
% 使用服务区筛选的同一近似：均匀8×8阵列因子及单阵元离轴衰减。
% 这是固定向下参考波束，不是对保存信道施加预编码后的用户专属波束。
beam_extent=max(120,max(abs(u(1:2,:)),[],'all')*1.4);
[bx,by]=meshgrid(linspace(-beam_extent,beam_extent,401));
vx=bx-s(1); vy=by-s(2); vz=0.0015-s(3);
range=sqrt(vx.^2+vy.^2+vz.^2);
ux=vx./range; uy=vy./range;
axfactor=zeros(size(bx)); ayfactor=zeros(size(bx));
for element=0:7
    axfactor=axfactor+exp(1j*pi*element*ux)/8;
    ayfactor=ayfactor+exp(1j*pi*element*uy)/8;
end
offaxis=acosd(-vz./range);
beam_db=20*log10(max(abs(axfactor.*ayfactor),eps))-12*(offaxis/65).^2;
fig=figure('Visible',visible,'Color','w');
imagesc(bx(1,:),by(:,1),max(beam_db,-30)); axis xy equal tight; hold on;
clim([-30 0]); cb=colorbar; cb.Label.String='Relative reference-beam gain (dB)';
[~,boundary]=contour(bx,by,beam_db,[-3 -3],'w-','LineWidth',2);
center=scatter(s(1),s(2),110,'w','+','LineWidth',2);
handles=gobjects(1,2);
for j=1:2
    handles(j)=scatter(u(1,j),u(2,j),90,colors(j,:),'filled','MarkerEdgeColor','w','LineWidth',1.5);
    text(u(1,j)+4,u(2,j)+5,sprintf('UE%d',j),'Color','w','FontWeight','bold');
end
xlabel('East / X (km)'); ylabel('North / Y (km)');
title({'Satellite reference beam | Ground footprint', ...
    'Uniform 8-by-8 array, nadir pointing, initial snapshot'});
legend([boundary,center,handles],{'-3 dB boundary','Beam center','UE1','UE2'}, ...
    'Location','southoutside','Orientation','horizontal');
save_plot(fig,folder,'08_satellite_beam_top_view');
% · 4：选择同一用户及端口对的28×144时频幅度
amp=abs(reshape(H(k,r,m,:,:),numel(t),numel(f)));
label=sprintf('Scene %d | SAT Tx%d to UE%d Rx%d',md.scene,m,k,r);
fig=figure('Visible',visible,'Color','w');
surf(f/1e6,t*1e6,amp,'EdgeColor','none'); xlabel('Frequency offset (MHz)');
ylabel('Time (us)'); zlabel('|H|'); title(label); colorbar; view(40,25);
save_plot(fig,folder,'04_time_frequency');
% · 5：首符号PDP，使用所选端口对真实多径系数与超额时延
c=md.cir{k}; p=abs(reshape(c.coeff(r,m,:,1),[],1)).^2;
d=reshape(c.excess_delay_s(r,m,:,1),[],1)*1e9; valid=p>0;
db=10*log10(p(valid));
fig=figure('Visible',visible,'Color','w');
stem(d(valid),db,'BaseValue',min(db)-3); grid on;
xlabel('Excess delay (ns)'); ylabel('Path power gain (dB)');
title([label,' | Symbol 1 PDP']); save_plot(fig,folder,'05_pdp');
% · 6：首末符号幅频响应
fig=figure('Visible',visible,'Color','w');
plot(f/1e6,amp(1,:),'-',f/1e6,amp(end,:),'--','LineWidth',1.5);
xlabel('Frequency offset (MHz)'); ylabel('|H|'); grid on; title(label);
legend(sprintf('Symbol 1 (%.3f us)',t(1)*1e6),sprintf('Symbol 28 (%.3f us)',t(end)*1e6));
save_plot(fig,folder,'06_first_last');
% · 7：初始簇中心AoD/AoA及模型簇功率；高斯平滑只用于显示
if ~isfield(c,'angles') || ~isfield(c.angles,'AoD_cb')
    warning('旧样本未保存角度参数；请使用新输出目录重新生成以绘制角谱。'); return;
end
a=c.angles; ad=mod(a.AoD_cb(:)+180,360)-180;
ar=mod(a.AoA_cb(:)+180,360)-180; pw=a.pow_cb(:); pw=pw/sum(pw);
griddeg=-180:5:180; [X,Y]=meshgrid(griddeg,griddeg); Z=zeros(size(X));
for j=1:numel(pw)
    dx=mod(X-ad(j)+180,360)-180; dy=mod(Y-ar(j)+180,360)-180;
    kernel=exp(-(dx.^2+dy.^2)/(2*7.5^2));
    Z=Z+pw(j)*kernel/sum(kernel(:));
end
fig=figure('Visible',visible,'Color','w');
surf(X,Y,10*log10(max(Z,max(Z(:))*1e-4)),'EdgeColor','none');
xlabel('Departure azimuth (deg)'); ylabel('Arrival azimuth (deg)');
zlabel('Relative cluster power (dB/bin)'); colorbar; view(40,30);
title(sprintf('Scene %d UE%d | Initial cluster angles, smoothed',md.scene,k));
save_plot(fig,folder,'07_angular_power');
end

function save_plot(fig,folder,name)
% · 统一字体、背景、网格和导出质量，不改变数据
if ~strcmp(name,'03_geometry'), fig.Position=[100 100 1000 700]; end
ax=findall(fig,'Type','axes');
for j=1:numel(ax)
    ax(j).FontName='Arial'; ax(j).FontSize=11; ax(j).LineWidth=0.8;
    ax(j).GridAlpha=0.15; ax(j).MinorGridAlpha=0.08;
    ax(j).Color=[0.985 0.99 0.995]; ax(j).Box='on';
    ax(j).Title.FontWeight='bold'; ax(j).Title.FontSize=13;
end
colormap(fig,parula(256));
exportgraphics(fig,fullfile(folder,[name,'.png']),'Resolution',200);
savefig(fig,fullfile(folder,[name,'.fig']));
end
