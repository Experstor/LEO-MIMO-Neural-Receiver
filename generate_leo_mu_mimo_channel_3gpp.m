% 3GPP TR 38.811 NTN-CDL-C, S-band rural LOS reference profiles.
% Four elevation groups; ideal synchronization and relative CDL delays only.
if ~exist('num_scenes','var'), num_scenes = 8000; end
if ~exist('output_dir','var')
    output_dir = 'D:\CODE\本科毕业设计\code\data\3gpp_ntn_cdl_c_los_final';
end
elevation_groups_deg = [30 50 70 90];
assert(mod(num_scenes,numel(elevation_groups_deg))==0, ...
    '场景数必须是四组仰角的整数倍');
if ~exist(output_dir,'dir'), mkdir(output_dir); end

fc = 2e9; c0 = 299792458; earth_radius_m = 6371e3;
altitude_m = 600e3; service_radius_m = 50e3;
scs = 30e3; frequencies_Hz = (-72:71)*scs;
num_symbols = 28; base_seed = 3; scenes_per_file = 10;
reference_elevations_deg = 10:10:90;
% TR 38.811 Table 6.7.2-7a, S-band rural LOS, columns 10:10:90 degrees.
mu_log10_ds = [-9.55 -8.68 -8.46 -8.36 -8.29 -8.26 -8.22 -8.20 -8.19];
mu_log10_asa = [-9.45 -4.45 -2.39 -1.28 -0.99 -1.05 -0.90 -0.89 -0.81];
mu_log10_zsa = [-4.20 -2.31 -0.28 -0.38 -0.38 -0.46 -0.49 -0.53 -0.46];
mu_k_dB = [24.72 12.31 8.05 6.21 5.04 4.42 3.92 3.65 3.59];
% TR 38.811 Table 6.6.2-3, S-band suburban/rural LOS.
sf_sigma_dB = [1.79 1.14 1.14 0.92 1.42 1.56 0.85 0.72 0.72];
base_power_dB = [-0.394 -10.618 -23.373];
base_delay = [0 0 14.8124];
base_k_dB = base_power_dB(1)-10*log10(sum(10.^(base_power_dB(2:3)/10)));
profiles = cell(1,numel(reference_elevations_deg));
for index = 1:numel(reference_elevations_deg)
    target_k_dB = mu_k_dB(index);
    target_ds_s = 10^mu_log10_ds(index);
    power_dB = base_power_dB;
    power_dB(2:3) = power_dB(2:3)+base_k_dB-target_k_dB;
    power = 10.^(power_dB/10); power = power/sum(power);
    mean_delay = sum(power.*base_delay);
    rms_delay = sqrt(sum(power.*(base_delay-mean_delay).^2));
    path_delay_s = [0 base_delay(3)*target_ds_s/rms_delay];
    first_cluster_dB = 10*log10(sum(10.^(power_dB(1:2)/10)));
    first_cluster_k_dB = power_dB(1)-power_dB(2);
    [aoa,asa_cluster] = scaled_cdl_angles([-180 -75.9],11,power_dB, ...
        10^mu_log10_asa(index),0,true);
    [zoa,zsa_cluster] = scaled_cdl_angles([40 87.1],7,power_dB, ...
        10^mu_log10_zsa(index),50-reference_elevations_deg(index),false);
    profiles{index} = struct('power_dB',power_dB,'delay_s',path_delay_s, ...
        'first_cluster_dB',first_cluster_dB, ...
        'first_cluster_k_dB',first_cluster_k_dB, ...
        'aoa_deg',aoa,'zoa_deg',zoa, ...
        'asa_cluster_deg',asa_cluster,'zsa_cluster_deg',zsa_cluster);
end

scene_groups = elevation_groups_deg(mod(0:num_scenes-1,4)+1);
split_code = zeros(1,num_scenes,'uint8');
rng(base_seed,'twister');
for group = 1:numel(elevation_groups_deg)
    indices = find(scene_groups==elevation_groups_deg(group));
    shuffled = indices(randperm(numel(indices)));
    n_train = round(0.70*numel(indices));
    n_val = round(0.15*numel(indices));
    split_code(shuffled(1:n_train)) = 1;
    split_code(shuffled(n_train+1:n_train+n_val)) = 2;
    split_code(shuffled(n_train+n_val+1:end)) = 3;
end
config = struct('num_scenes',num_scenes, ...
    'scenario','3GPP_TR_38_811_NTN_CDL_C_Rural_LOS_MultiElevation', ...
    'elevation_groups_deg',elevation_groups_deg, ...
    'reference_elevations_deg',reference_elevations_deg, ...
    'mu_log10_ds',mu_log10_ds,'mu_log10_asa',mu_log10_asa, ...
    'mu_log10_zsa',mu_log10_zsa,'mu_k_dB',mu_k_dB, ...
    'sf_sigma_dB',sf_sigma_dB,'base_power_dB',base_power_dB, ...
    'base_delay',base_delay,'fc',fc,'altitude_m',altitude_m, ...
    'earth_radius_m',earth_radius_m,'service_radius_m',service_radius_m, ...
    'scs',scs,'frequencies_Hz',frequencies_Hz,'num_symbols',num_symbols, ...
    'dimension_order','scene,user,rx,tx,symbol,subcarrier', ...
    'base_seed',base_seed,'split_code',split_code, ...
    'absolute_delay','excluded','synchronization','ideal', ...
    'time_model','quasi_static_1ms', ...
    'large_scale_parameters','per_elevation_reference_medians', ...
    'path_gain_normalization','enabled','channel_output_normalization','disabled', ...
    'tx_element','38.901','rx_element','isotropic', ...
    'tx_polarization','circular_from_0_90_linear_ports', ...
    'tx_polarization_weights',[1 1j]/sqrt(2),'rx_polarization_deg',0);
config_file = fullfile(output_dir,'configuration.mat');
if exist(config_file,'file')
    previous = load(config_file,'config');
    assert(isequaln(previous.config,config),'配置已改变，请使用新的输出目录');
end
save(config_file,'config');
split_names = ["train" "val" "test"];
split_labels = reshape(split_names(double(split_code)),[],1);
scene_index = table((1:num_scenes)',scene_groups', ...
    split_labels, ...
    'VariableNames',{'scene','center_elevation_deg','split'});
writetable(scene_index,fullfile(output_dir,'scene_index.csv'));

for scene = 1:num_scenes
    shard = ceil(scene/scenes_per_file);
    row = mod(scene-1,scenes_per_file)+1;
    filename = fullfile(output_dir,sprintf('H_%05d.mat',shard));
    if exist(filename,'file')
        done = load(filename,'completed');
        if done.completed(row), continue; end
    else
        completed = false(1,scenes_per_file);
        save(filename,'completed','-v7.3');
    end
    rng(base_seed+scene,'twister');
    center_elevation_deg = scene_groups(scene);
    center_slant_m = sqrt(earth_radius_m^2*sind(center_elevation_deg)^2 + ...
        altitude_m^2+2*altitude_m*earth_radius_m) - ...
        earth_radius_m*sind(center_elevation_deg);
    satellite_m = [center_slant_m*cosd(center_elevation_deg);0; ...
        center_slant_m*sind(center_elevation_deg)];
    tx_orientation = [180;center_elevation_deg;0];
    users_m = zeros(3,2);
    for user = 1:2
        radius = service_radius_m*sqrt(rand);
        azimuth = 2*pi*rand;
        users_m(:,user) = [radius*cos(azimuth);radius*sin(azimuth);1.5];
    end
    H_scene = complex(zeros(2,2,64,num_symbols,144,'single'));
    metadata = struct('scene',scene,'center_elevation_deg',center_elevation_deg, ...
        'split_code',split_code(scene),'users_m',users_m, ...
        'satellite_m',satellite_m,'tx_orientation_deg',tx_orientation, ...
        'elevation_deg',zeros(1,2),'reference_elevation_deg',zeros(1,2), ...
        'distance_m',zeros(1,2),'fspl_dB',zeros(1,2), ...
        'shadow_fading_dB',zeros(1,2),'path_gain_dB',zeros(1,2), ...
        'target_k_dB',zeros(1,2),'target_ds_s',zeros(1,2), ...
        'target_asa_deg',zeros(1,2),'target_zsa_deg',zeros(1,2), ...
        'sf_sigma_dB',zeros(1,2),'path_power_dB',zeros(2,3), ...
        'aoa_deg',zeros(2,2),'zoa_deg',zeros(2,2), ...
        'asa_cluster_deg',zeros(1,2),'zsa_cluster_deg',zeros(1,2), ...
        'cir_coeff',{cell(1,2)},'cir_delay_s',{cell(1,2)});
    for user = 1:2
        v = users_m(:,user)-satellite_m;
        distance = norm(v);
        elevation = atan2d(-v(3),hypot(v(1),v(2)));
        [~,ref_index] = min(abs(reference_elevations_deg-elevation));
        profile = profiles{ref_index};
        azimuth = atan2d(v(2),v(1));
        cdl = nrCDLChannel;
        cdl.DelayProfile = 'Custom';
        cdl.PathDelays = profile.delay_s;
        cdl.AveragePathGains = [profile.first_cluster_dB profile.power_dB(3)];
        cdl.AnglesAoD = [azimuth azimuth];
        cdl.AnglesAoA = profile.aoa_deg;
        cdl.AnglesZoD = [90+elevation 90+elevation];
        cdl.AnglesZoA = profile.zoa_deg;
        cdl.HasLOSCluster = true;
        cdl.KFactorFirstCluster = profile.first_cluster_k_dB;
        cdl.AngleSpreads = [0 profile.asa_cluster_deg 0 profile.zsa_cluster_deg];
        cdl.XPR = 16;
        cdl.TransmitAntennaArray.Size = [8 8 2 1 1];
        cdl.ReceiveAntennaArray.Size = [1 2 1 1 1];
        cdl.TransmitAntennaArray.ElementSpacing = [0.5 0.5 1 1];
        cdl.ReceiveAntennaArray.ElementSpacing = [0.5 0.5 1 1];
        cdl.TransmitAntennaArray.Element = '38.901';
        cdl.ReceiveAntennaArray.Element = 'isotropic';
        cdl.TransmitAntennaArray.PolarizationAngles = [0 90];
        cdl.ReceiveAntennaArray.PolarizationAngles = [0 90];
        cdl.TransmitArrayOrientation = tx_orientation;
        cdl.ReceiveArrayOrientation = [profile.aoa_deg(1);profile.zoa_deg(1)-90;0];
        cdl.CarrierFrequency = fc;
        cdl.SampleRate = 7.68e6;
        cdl.MaximumDopplerShift = 0;
        cdl.ChannelFiltering = false;
        cdl.NumTimeSamples = 1;
        cdl.NormalizePathGains = true;
        cdl.NormalizeChannelOutputs = false;
        cdl.Seed = base_seed+100000+scene*2+user;
        [gains,~] = cdl();
        assert(isequal(size(gains),[1,3,128,2]),'CDL 路径增益维度不符');
        gains = permute(squeeze(gains),[3,2,1]); % rx, tx, path
        gains = (gains(:,1:64,:) + 1j*gains(:,65:128,:))/sqrt(2);
        delay = [0 0 profile.delay_s(2)];
        response = complex(zeros(2,64,144));
        for path = 1:3
            response = response+gains(:,:,path).* ...
                reshape(exp(-1j*2*pi*frequencies_Hz*delay(path)),1,1,[]);
        end
        fspl = 20*log10(4*pi*distance*fc/c0);
        sf = sf_sigma_dB(ref_index)*randn;
        path_gain = -fspl-sf;
        response = response*10^(path_gain/20);
        H_scene(user,:,:,:,:) = reshape(single(permute(repmat(response,1,1,1,num_symbols),[1,2,4,3])), ...
            1,2,64,num_symbols,144);
        metadata.elevation_deg(user) = elevation;
        metadata.reference_elevation_deg(user) = reference_elevations_deg(ref_index);
        metadata.distance_m(user) = distance;
        metadata.fspl_dB(user) = fspl;
        metadata.shadow_fading_dB(user) = sf;
        metadata.path_gain_dB(user) = path_gain;
        metadata.target_k_dB(user) = mu_k_dB(ref_index);
        metadata.target_ds_s(user) = 10^mu_log10_ds(ref_index);
        metadata.target_asa_deg(user) = 10^mu_log10_asa(ref_index);
        metadata.target_zsa_deg(user) = 10^mu_log10_zsa(ref_index);
        metadata.sf_sigma_dB(user) = sf_sigma_dB(ref_index);
        metadata.path_power_dB(user,:) = profile.power_dB;
        metadata.aoa_deg(user,:) = profile.aoa_deg;
        metadata.zoa_deg(user,:) = profile.zoa_deg;
        metadata.asa_cluster_deg(user) = profile.asa_cluster_deg;
        metadata.zsa_cluster_deg(user) = profile.zsa_cluster_deg;
        metadata.cir_coeff{user} = gains*10^(path_gain/20);
        metadata.cir_delay_s{user} = delay;
    end
    assert(all(isfinite(H_scene(:))),'信道包含非有限值');
    m = matfile(filename,'Writable',true);
    m.H(row,1:2,1:2,1:64,1:num_symbols,1:144) = ...
        reshape(H_scene,1,2,2,64,num_symbols,144);
    m.metadata(1,row) = {metadata};
    m.completed(1,row) = true;
    if mod(scene,100)==0 || scene==num_scenes
        fprintf('已完成 %d/%d\n',scene,num_scenes);
    end
end

function [centers,cluster_spread] = scaled_cdl_angles(centers0,spread0,power_dB,target,shift,is_azimuth)
    rays = [-0.0447,0.0447,-0.1413,0.1413,-0.2492,0.2492, ...
        -0.3715,0.3715,-0.5129,0.5129,-0.6797,0.6797, ...
        -0.8844,0.8844,-1.1481,1.1481,-1.5195,1.5195,-2.1551,2.1551];
    angles = [centers0(1),centers0(1)+spread0*rays,centers0(2)+spread0*rays];
    weights = [10^(power_dB(1)/10), ...
        repmat(10^(power_dB(2)/10)/20,1,20), ...
        repmat(10^(power_dB(3)/10)/20,1,20)];
    resultant = sum(weights.*exp(1j*deg2rad(angles)))/sum(weights);
    model_spread = rad2deg(sqrt(-2*log(abs(resultant))));
    mean_angle = rad2deg(angle(resultant));
    assert(target<model_spread,'目标角扩展超出 CDL 参考模型范围');
    low = 0; high = 1;
    for iteration = 1:45
        factor = (low+high)/2;
        trial = mean_angle+factor*(mod(centers0-mean_angle+180,360)-180)+shift;
        if is_azimuth
            trial = mod(trial+180,360)-180;
        else
            trial = abs(mod(trial+180,360)-180);
        end
        ray_angles = [trial(1),trial(1)+spread0*factor*rays, ...
            trial(2)+spread0*factor*rays];
        actual = rad2deg(sqrt(-2*log(abs(sum(weights.*exp(1j*deg2rad(ray_angles)))/sum(weights)))));
        if actual<target, low=factor; else, high=factor; end
    end
    centers = trial;
    cluster_spread = spread0*factor;
end
