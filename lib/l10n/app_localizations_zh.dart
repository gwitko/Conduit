// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get actionCancel => '取消';

  @override
  String get actionClose => '关闭';

  @override
  String get actionDone => '完成';

  @override
  String get actionAdd => '添加';

  @override
  String get actionRemove => '移除';

  @override
  String get actionDelete => '删除';

  @override
  String get actionRename => '重命名';

  @override
  String get actionEdit => '编辑';

  @override
  String get actionSave => '保存';

  @override
  String get actionBack => '返回';

  @override
  String get actionCopy => '复制';

  @override
  String get actionReset => '重置';

  @override
  String get actionRetry => '重试';

  @override
  String get actionContinue => '继续';

  @override
  String get actionImport => '导入';

  @override
  String get actionPaste => '粘贴';

  @override
  String get actionGenerate => '生成';

  @override
  String get actionUpload => '上传';

  @override
  String get actionInstall => '安装';

  @override
  String get actionCreate => '创建';

  @override
  String get actionReplace => '替换';

  @override
  String get actionTrust => '信任';

  @override
  String get actionReject => '拒绝';

  @override
  String get actionForget => '忘记';

  @override
  String get actionReinstall => '重新安装';

  @override
  String get actionUnlock => '解锁';

  @override
  String get actionTryAgain => '重试';

  @override
  String get actionShow => '显示';

  @override
  String get actionHide => '隐藏';

  @override
  String get actionClear => '清除';

  @override
  String get actionManage => '管理';

  @override
  String get actionRefresh => '刷新';

  @override
  String get actionReconnect => '重新连接';

  @override
  String get labelPassword => '密码';

  @override
  String get labelLabel => '标签';

  @override
  String get labelName => '名称';

  @override
  String get labelText => '文本';

  @override
  String get labelHost => '主机';

  @override
  String get hostFormHost => '主机或 IP';

  @override
  String get hostFormPort => '端口';

  @override
  String get hostFormUsername => '用户名';

  @override
  String get hostFormDisplayName => '显示名称';

  @override
  String get hostFormSectionConnection => '连接';

  @override
  String get hostFormSectionAuthentication => '认证';

  @override
  String get hostFormSectionAdvanced => '高级';

  @override
  String get labelAlgorithm => '算法';

  @override
  String get labelFingerprint => '指纹';

  @override
  String get labelVersion => '版本';

  @override
  String get labelDistribution => '发行版';

  @override
  String get labelDiskUsage => '磁盘占用';

  @override
  String get labelAndroidFiles => 'Android 文件';

  @override
  String get labelTags => '标签';

  @override
  String get labelFiles => '文件';

  @override
  String get labelMachines => '设备';

  @override
  String get labelSnippets => '片段';

  @override
  String get terminalCloseCompose => '关闭输入栏';

  @override
  String get actionCopyPath => '复制路径';

  @override
  String get actionDownload => '下载';

  @override
  String get actionDownloadAsTar => '下载为 tar';

  @override
  String get labelOpenSourceLicenses => '开源许可';

  @override
  String get securityKeyChooseTitle => '选择安全密钥';

  @override
  String get securityKeyPinLabel => 'FIDO2 PIN';

  @override
  String get securityKeyPinTitle => '安全密钥 PIN';

  @override
  String get securityKeyPinBody => '请输入硬件安全密钥的 PIN 码。';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionGeneral => '通用';

  @override
  String get settingsSectionSecurity => '安全';

  @override
  String get settingsSectionData => '数据';

  @override
  String get settingsSectionAbout => '关于';

  @override
  String get settingsAppearanceHint => '主题、配色和主屏幕';

  @override
  String get settingsTerminalHint => '字体、附加键、鼠标和标签页';

  @override
  String get settingsKeysHint => '用于登录的密钥：SSH、安全密钥、新设备';

  @override
  String get settingsTrustedKeysHint => '你信任的服务器，按主机密钥或证书颁发机构';

  @override
  String get actionConnect => '连接';

  @override
  String get hostsAlreadySavedTitle => '机器已保存';

  @override
  String hostsAlreadySavedBody(String name, String endpoint) {
    return '$name 已保存为 $endpoint。要直接连接它，而不是再添加一份吗？';
  }

  @override
  String get sshPasswordAfterKeyHelper => '服务器在密钥认证之后要求输入此密码。';

  @override
  String get terminalUploadReadFailed => '无法读取所选文件。';

  @override
  String get uploadTitleConfirming => '上传到服务器';

  @override
  String get uploadTitleConnecting => '正在连接…';

  @override
  String get uploadTitleUploading => '正在上传…';

  @override
  String get uploadTitleSuccess => '已上传';

  @override
  String get uploadTitleFailed => '上传失败';

  @override
  String get uploadTitleCancelled => '上传已取消';

  @override
  String get uploadFailedBody => '上传失败。未插入任何内容；已上传的文件仍保留在服务器上。';

  @override
  String get uploadCopyPaths => '复制路径';

  @override
  String get uploadPathsCopied => '已复制远程路径。';

  @override
  String get uploadInsertPath => '插入路径';

  @override
  String uploadProgress(String sent, String total) {
    return '$sent / $total';
  }

  @override
  String get hardwareKeyChooseResident => '选择驻留密钥';

  @override
  String get keySourceFromKey => '从密钥读取';

  @override
  String get hostFormPasswordAfterKey => '密钥之后的密码（可选）';

  @override
  String get hostFormPasswordAfterKeyHint =>
      '仅在服务器在密钥之后还要求密码时发送，例如 AuthenticationMethods publickey,password。留空则在连接时询问。';

  @override
  String get hostFormUploadDirectory => '上传目录';

  @override
  String get hostFormUploadDirectoryHint =>
      '按键行中上传键存放手机文件的位置。留空则使用 ~/.conduit/uploads，每天一个文件夹。';

  @override
  String get hostFormUploadCleanup => '多久后删除我的上传';

  @override
  String get hostFormUploadCleanupHint => '只会删除 Conduit 自己上传的文件，在下次上传到这台机器时执行。';

  @override
  String get hostFormUploadCleanupNever => '从不';

  @override
  String hostFormUploadCleanupDays(int days) {
    return '$days 天';
  }

  @override
  String get bastionTitle => 'SSH 跳板机';

  @override
  String get bastionCaption => '此机器的可选跳板主机，类似 ssh -J。';

  @override
  String get bastionEnable => '通过跳板机连接';

  @override
  String get bastionEnableHint => '访问只能通过跳板主机到达的机器。';

  @override
  String get bastionSource => '跳板机来源';

  @override
  String get bastionSourceHint => '复用已保存的机器，或在下方输入一次性的跳板机。';

  @override
  String get bastionManual => '手动配置';

  @override
  String get bastionMissing => '机器不存在';

  @override
  String get bastionHost => '跳板机主机或 IP';

  @override
  String get bastionUsername => '跳板机用户名';

  @override
  String get bastionAuth => '跳板机认证方式';

  @override
  String get bastionPassword => '跳板机密码';

  @override
  String get bastionPrivateKey => '跳板机私钥';

  @override
  String get bastionPassphrase => '跳板机密钥口令';

  @override
  String get bastionPassphraseHint => '可选。未加密的密钥请留空。';

  @override
  String get terminalVoiceUnavailable => '未安装语音输入应用。';

  @override
  String get actionUndo => '撤销';

  @override
  String get keyRowsHint => '点按按键可修改。长按拖动可移动，也可拖到其他行。更改会自动保存。';

  @override
  String get keyRowsPreview => '预览';

  @override
  String get keyRowsAddKey => '添加按键';

  @override
  String get keyRowsShorter => '降低行高';

  @override
  String get keyRowsTaller => '增加行高';

  @override
  String get keyRowsMoveUp => '上移此行';

  @override
  String get keyRowsMoveDown => '下移此行';

  @override
  String get keyRowsRowOptions => '行选项';

  @override
  String get keyRowsEmpty => '此行为空。请添加按键，否则离开时将删除此行。';

  @override
  String get keyRowsResetDone => '按键行已恢复默认';

  @override
  String get keyMoveLeft => '左移';

  @override
  String get keyMoveRight => '右移';

  @override
  String keyMoveToRow(int index) {
    return '移到第 $index 行';
  }

  @override
  String keyPickerTitle(int index) {
    return '添加按键到第 $index 行';
  }

  @override
  String get keyPickerInUse => '已在某一行中';

  @override
  String get keyGroupEssentials => '常用';

  @override
  String get keyGroupNavigation => '导航';

  @override
  String get keyGroupControl => '控制键';

  @override
  String get keyGroupSymbols => '符号';

  @override
  String get keyGroupTools => '工具';

  @override
  String get keyGroupTmux => 'tmux';

  @override
  String get keyGroupCustom => '自定义';

  @override
  String get keyCustomHint => '发送文本、命令或任意 Ctrl 组合键';

  @override
  String get hostFormSftpStartDirectory => 'SFTP 起始文件夹';

  @override
  String get hostFormSftpStartDirectoryHint =>
      '留空以使用服务器的主文件夹。设置绝对服务器路径（例如 /incoming）以跳过主文件夹查找。';

  @override
  String get hostFormSftpStartDirectoryError => '请输入以 / 开头的服务器绝对路径。';

  @override
  String get hostFormTmuxPrefixCustom => '自定义';

  @override
  String get hostFormTmuxCustomPrefix => '自定义前缀';

  @override
  String get hostFormTmuxCustomPrefixHint =>
      '按 tmux.conf 的写法填写，例如 C-Space、C-s、M-a 或 `';

  @override
  String get hostFormTmuxCustomPrefixError =>
      '请使用 tmux 按键写法，例如 C-s、C-Space 或 M-a';

  @override
  String get languageTitle => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageSubtitle => '立即对整个应用生效，无需重启。';

  @override
  String get appearanceTitle => '外观';

  @override
  String get appearanceSubtitle => '挑选一套开发者配色。主界面、编辑器和对话框共用同一套外观。';

  @override
  String get appearanceShowLocalShell => '显示本地 Shell';

  @override
  String get appearanceShowLocalShellHint => '在主界面显示本地终端快捷入口。';

  @override
  String get backupTitle => '备份与恢复';

  @override
  String get appearanceBackupRestoreHint => '导出设置与设备，或导入已保存的备份。';

  @override
  String get appearanceThemeSystem => '跟随系统';

  @override
  String get appearanceThemeDark => '深色';

  @override
  String get appearanceThemeLight => '浅色';

  @override
  String get appearanceFontSize => '字号';

  @override
  String get appearanceKeyRows => '按键行';

  @override
  String get appearanceEnterSends => '回车即发送';

  @override
  String get appearanceSendMouseTaps => '发送鼠标点按';

  @override
  String get appearanceSendMouseTapsHint => '当应用启用鼠标跟踪时，把终端中的点击转发为鼠标点击。';

  @override
  String get appearanceCloseTabOnExit => 'Shell 退出时关闭标签页';

  @override
  String get appearanceCloseTabOnExitHint =>
      '输入 exit 或按 Ctrl-D 会关闭标签页。连接意外断开时保持打开。';

  @override
  String get appearanceComposeVoiceButton => '撰写栏语音输入';

  @override
  String get appearanceComposeVoiceButtonHint => '安装了语音识别应用时，在撰写输入框旁显示麦克风按钮。';

  @override
  String get aboutTitle => '关于 Conduit';

  @override
  String aboutVersion(String version, String build) {
    return '版本 $version（$build）';
  }

  @override
  String get aboutSource => '源代码';

  @override
  String get aboutReportIssue => '反馈问题';

  @override
  String get aboutReportIssueHint => '请先复制调试信息，再粘贴到问题中。';

  @override
  String get aboutCopyDebugInfo => '复制调试信息';

  @override
  String get aboutCopyDebugInfoHint => '应用版本、系统和设备信息，用于问题反馈。';

  @override
  String get aboutDebugInfoCopied => '已复制调试信息';

  @override
  String get aboutLinkCopied => '已复制链接';

  @override
  String get aboutLicenses => '开源许可';

  @override
  String get appearanceGlobalSnippets => '全局片段';

  @override
  String get appearanceGlobalSnippetsHint => '在所有设备的「片段」按键行菜单中显示。';

  @override
  String get appearanceAddRow => '添加一行';

  @override
  String get appearanceEditKeys => '编辑按键';

  @override
  String get appearanceRemoveRow => '移除该行';

  @override
  String get appearanceCustom => '自定义';

  @override
  String get appearanceCustomKey => '自定义按键';

  @override
  String get appearanceSendEnterAfterText => '文本后发送回车';

  @override
  String get appearanceControlKey => '控制键';

  @override
  String get appearanceKeyPassphraseHint => '留空表示密钥不加密。';

  @override
  String get appearanceTmuxPrefixHint => '供 Tmux 与 Tmux+ 按键行按钮使用。';

  @override
  String get appearanceTmuxSessionHint => '附加到 tmux、zellij 或 Herdr 会话；不存在则创建。';

  @override
  String get appearanceTmuxAutostart => 'Conduit 会附加到该会话；不存在则创建。';

  @override
  String get appearanceDisableRunOnConnect => '取消连接时执行';

  @override
  String get appearanceRunOnConnect => '连接时执行';

  @override
  String appearanceRowLabel(int index) {
    return '第 $index 行';
  }

  @override
  String appearanceKeyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个按键',
    );
    return '$_temp0';
  }

  @override
  String get paletteCaptionCatppuccin => '摩卡色调，沉稳精致';

  @override
  String get paletteCaptionTokyoNight => '深蓝 IDE 专注色调';

  @override
  String get paletteCaptionDracula => '高对比霓虹经典';

  @override
  String get paletteCaptionNord => '极地冷调，克制清冷';

  @override
  String get paletteCaptionGruvbox => '温暖的复古终端气息';

  @override
  String get paletteCaptionSolarized => '均衡低眩光对比';

  @override
  String get paletteCaptionOneDark => 'Atom 风格编辑器，宁静耐看';

  @override
  String get paletteCaptionRosePine => '柔和暮色，对比较弱';

  @override
  String get paletteCaptionEverforest => '绿色低眩光林地质感';

  @override
  String get paletteCaptionMonokai => '经典浓烈代码配色';

  @override
  String get paletteCaptionAyuDark => '温暖琥珀夜间编码';

  @override
  String get paletteCaptionKanagawa => '淡墨与海浪色调';

  @override
  String get paletteCaptionNightOwl => '清爽蓝调，深夜专注';

  @override
  String get paletteCaptionPalenight => '柔和紫罗兰编辑器辉光';

  @override
  String get paletteCaptionSynthwave => '电光复古终端冲击感';

  @override
  String get paletteCaptionGithubDark => '安静的现代代码对比';

  @override
  String get paletteCaptionHorizon => '温暖的黄昏粉与青绿';

  @override
  String get paletteCaptionIceberg => '清冷的蓝色深处';

  @override
  String get paletteCaptionSonokai => '高对比度的鲜艳色调';

  @override
  String get paletteCaptionZenburn => '低对比度的经典沉静';

  @override
  String get paletteCaptionCarbonfox => '碳黑底色，霓虹光晕';

  @override
  String get paletteCaptionPoimandres => '深石板上的极简青绿';

  @override
  String get hostsLock => '锁定';

  @override
  String get hostsStatSaved => '已保存';

  @override
  String get hostsResumeSessions => '恢复会话';

  @override
  String get hostsSavedMachines => '远程';

  @override
  String get hostsSavedMachinesHint => '你已保存的 SSH 与 Mosh 连接。';

  @override
  String get hostsSortMachines => '排序设备';

  @override
  String get hostsErrorTitle => '出错了';

  @override
  String get hostsEmptyTitle => '还没有保存的设备';

  @override
  String get commonNoMatches => '无匹配结果';

  @override
  String get commonNoMatchesHint => '换个关键词，或清除筛选条件。';

  @override
  String get hostsPickMachine => '选择一台设备即可打开新标签页。';

  @override
  String get hostsGrantFileAccess => '请授予文件访问权限，然后重新打开 Shell。';

  @override
  String get hostsDuplicateTitle => '复制设备';

  @override
  String get hostsDuplicateBody => '是否把已保存的密码与密钥材料复制到新设备？';

  @override
  String get hostsDuplicateWithoutSecrets => '不含密钥信息';

  @override
  String get hostsDuplicateWithSecrets => '复制密钥信息';

  @override
  String get hostsDeleteTitle => '删除设备？';

  @override
  String hostsCopiedEndpoint(String endpoint) {
    return '已复制 $endpoint';
  }

  @override
  String hostsDeleteBody(String name) {
    return 'Conduit 将忘记“$name”。';
  }

  @override
  String hostsActiveSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个活动',
    );
    return '$_temp0';
  }

  @override
  String get hostFormEditTitle => '编辑设备';

  @override
  String get hostFormNewTitle => '新设备';

  @override
  String get hostFormEditSubtitle => '修改连接信息与凭据。';

  @override
  String get hostFormNewSubtitle => '连接配置与凭据。';

  @override
  String get hostFormSave => '保存更改';

  @override
  String get hostFormAdd => '添加设备';

  @override
  String get hostFormStoredLocally => '仅保存在本机 • 绝不上传云端';

  @override
  String get hostFormRenameHardwareKey => '重命名硬件密钥';

  @override
  String hostFormRemoveHardwareKeyTitle(String label) {
    return '移除“$label”？';
  }

  @override
  String get hostFormRemoveHardwareKeyBody => '仅从该主机移除这份存根，安全密钥与服务器不受影响。';

  @override
  String get hostFormReplaceKeyTitle => '替换密钥？';

  @override
  String get hostFormReplaceKeyBody => '私钥内容已存在，要替换吗？';

  @override
  String get hostFormGenerateKeyTitle => '生成 Ed25519 密钥';

  @override
  String get hostFormGenerateKeyBody => '将在本机生成一对新密钥，随后显示公钥，便于你添加到服务器。';

  @override
  String get hostFormKeyLabelHint => '用作密钥备注。';

  @override
  String get hostFormKeyPassphrase => '口令（可选）';

  @override
  String get hostFormKeyPassphraseHint => '用于加密私钥，留空则不加密。';

  @override
  String get hostFormOfferTempKey => '提供临时公钥';

  @override
  String get hostFormOfferTempKeyHint => '适用于在外部完成认证、但仍需尝试公钥登录的服务器。';

  @override
  String get hostFormPrivateKey => '私钥';

  @override
  String get hostFormKeyPassphraseLabel => '密钥口令';

  @override
  String get hostFormPrivateKeyHint => '使用普通 SSH 私钥。若密钥已加密，请在下方填入口令。';

  @override
  String get hostFormPrivateKeyEmpty => '导入、粘贴或生成密钥。';

  @override
  String get hostFormForwardAgent => '转发 SSH agent';

  @override
  String get hostFormForwardAgentHint => '允许你连接的主机借用该密钥继续认证跳转。硬件密钥每次使用都需触碰确认。';

  @override
  String get hostFormConnectionTimeout => '连接超时';

  @override
  String get hostFormSftpOnly => '仅 SFTP';

  @override
  String get hostFormSftpOnlyHint => '连接时打开文件浏览器，而不是终端。';

  @override
  String get hostFormConnectWithMosh => '使用 Mosh 连接';

  @override
  String get hostFormConnectWithMoshHint =>
      '基于 SSH 的漫游 UDP 会话。需要主机安装 mosh-server 并开放 UDP 端口。';

  @override
  String get hostFormMoshLocale => 'Mosh 语言环境';

  @override
  String get hostFormMoshLocaleHint => '必须是主机上已安装的 UTF-8 语言环境。';

  @override
  String get hostFormMoshPorts => 'Mosh UDP 端口';

  @override
  String get hostFormMoshPortsHint =>
      '端口或端口范围，例如 60000:61000。留空则用 60001:60999。';

  @override
  String get sshErrorSavedKeyMissing => '这台机器没有密钥。它使用的已保存密钥可能已从“密钥”中删除。';

  @override
  String get keysTitle => '我的密钥';

  @override
  String get keysAuthorizeTitle => '允许其他设备登录';

  @override
  String get keysAuthorizeHint => '将其公钥添加到你的机器的 authorized_keys。';

  @override
  String get authorizeKeyBody =>
      '在新设备上打开它的密钥并点按“显示二维码”。用任意二维码扫描器在此扫描(或直接复制密钥),粘贴到下方,然后选择它可以登录的机器。';

  @override
  String get authorizeKeyField => '公钥';

  @override
  String get authorizeKeyInvalid => '请粘贴 OpenSSH 公钥,例如 ssh-ed25519 AAAA…';

  @override
  String get authorizeKeyMachines => '机器';

  @override
  String authorizeKeyAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '添加到 $count 台机器',
      zero: '添加到机器',
    );
    return '$_temp0';
  }

  @override
  String get authorizeKeyAdded => '已添加到 authorized_keys';

  @override
  String get authorizeKeyPresent => 'authorized_keys 中已存在';

  @override
  String get publicKeyShowQr => '显示二维码';

  @override
  String get publicKeyQrHint =>
      '在已能访问你的机器的设备上，打开“设置”→“我的密钥”→“允许其他设备登录”，并在那里粘贴此密钥。';

  @override
  String get keysAdd => '添加密钥';

  @override
  String get keysCaption => '密钥只需保存一次，即可用于多台机器。在这里编辑它，就能一次性在所有机器上更换。';

  @override
  String get keysImportTitle => '把机器上的密钥移到这里';

  @override
  String keysImportHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 台机器各自保存了密钥。相同的密钥会合并为一条。',
    );
    return '$_temp0';
  }

  @override
  String get keysEmpty => '还没有保存的密钥。';

  @override
  String get keysAddPrivate => '私钥';

  @override
  String get keysAddPrivateHint => '导入文件、粘贴，或生成新的 Ed25519 密钥';

  @override
  String get keysAddHardware => '安全密钥';

  @override
  String get keysAddHardwareHint => 'FIDO 密钥，例如 YubiKey（ed25519-sk、ecdsa-sk）';

  @override
  String get keysDefaultHardwareName => '安全密钥';

  @override
  String get keysMachines => '机器';

  @override
  String keysUsedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台机器在用',
      zero: '尚未使用',
    );
    return '$_temp0';
  }

  @override
  String get keysPublicKey => '公钥';

  @override
  String get keysEdit => '编辑密钥';

  @override
  String get keysEditHint => '重命名，或替换密钥以在所有机器上更换';

  @override
  String keysMachinesTitle(String name) {
    return '使用 $name 的机器';
  }

  @override
  String get keysNoKeyMachines => '还没有机器使用密钥认证。请先在机器设置中选择“私钥”。';

  @override
  String get keysNoHardwareMachines => '还没有机器使用安全密钥认证。请先在机器设置中选择“安全密钥”。';

  @override
  String keysDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get keysDeleteUnused => '没有机器使用这个密钥。';

  @override
  String keysDeleteUsed(String machines) {
    return '它将从这些机器上移除：$machines。这些机器需要其他密钥才能连接。';
  }

  @override
  String keysImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已从机器保存 $count 个密钥',
      zero: '机器现在使用已保存的密钥',
    );
    return '$_temp0';
  }

  @override
  String get keysSaveFailed => '无法更新密钥';

  @override
  String get keysEncrypted => '加密的密钥';

  @override
  String get keysNeedsPassphrase => '这个密钥已加密，请输入密码。';

  @override
  String get keysWrongPassphrase => '密钥密码错误。';

  @override
  String get keysName => '名称';

  @override
  String get keysNameHint => '例如：笔记本密钥';

  @override
  String get keysRotateHint => '替换密钥会在所有使用它的机器上生效。';

  @override
  String get keysRequireApproval => '每次使用前询问';

  @override
  String get keysRequireApprovalHint =>
      '每次使用此密钥登录时都需要面容 ID、指纹或设备密码，包括从设备转发来的请求。';

  @override
  String keyUseTitle(String keyName) {
    return '使用密钥“$keyName”？';
  }

  @override
  String keyUseLoginBody(String machine, String user) {
    return '$machine 上的程序想以“$user”身份登录另一台设备。';
  }

  @override
  String keyUseSignBody(String machine) {
    return '$machine 上的程序想签名的内容不是 SSH 登录。';
  }

  @override
  String get keyUseWarning => '仅在您预期会收到此请求时才批准。';

  @override
  String get keyUseApprove => '批准';

  @override
  String get keyUseDeny => '拒绝';

  @override
  String keyUseAuthReason(String keyName) {
    return '使用 SSH 密钥“$keyName”。';
  }

  @override
  String get hostFormSavedKeys => '已保存的密钥';

  @override
  String get hostFormSavedKeysHint => '来自“密钥”，与下面的密钥一起使用。';

  @override
  String get hostFormSavedKeysNone => '没有这类已保存的密钥。可在“密钥”中添加。';

  @override
  String get hostFormSaveToKeys => '保存到密钥';

  @override
  String get hostFormSavedToKeys => '已保存到密钥。这台机器现在从那里使用它。';

  @override
  String get hostCardAddToHomeScreen => '添加到主屏幕';

  @override
  String get hostsShortcutUnsupported => '你的启动器不支持主屏幕快捷方式';

  @override
  String get hostFormWakeOnLan => '网络唤醒';

  @override
  String get hostFormWakeOnLanHint =>
      '可选，填 MAC 地址。Conduit 会在连接前唤醒这台机器，并最多等待 90 秒让它启动。需要时可加广播地址：aa:bb:cc:dd:ee:ff 192.168.1.255';

  @override
  String get hostFormPortForwards => '端口转发';

  @override
  String get hostFormPortForwardsHint =>
      '每行一条，写法同 ssh。L 8080:localhost:80 把本机 8080 端口转到服务器上的 localhost:80；R 9000:localhost:3000 把服务器 9000 端口转到本机的 localhost:3000；D 1080 启动 SOCKS 代理。终端打开时生效，Mosh 不支持。';

  @override
  String get inlineImageTitle => '图片';

  @override
  String get inlineImageSaved => '图片已保存';

  @override
  String get inlineImageSaveFailed => '无法保存图片';

  @override
  String get inlineImageUnsupported => '无法显示这种图片格式。支持 PNG、JPEG、GIF 和 WebP。';

  @override
  String get hostFormMoshCommand => 'mosh-server 命令';

  @override
  String get hostFormMoshCommandHint =>
      '可选。运行这条完整命令代替内置命令，并忽略上面的区域设置和端口。它必须输出 MOSH CONNECT 行。';

  @override
  String get hostFormPredictiveEcho => '预测回显（实验性）';

  @override
  String get hostFormPredictiveEchoHint => '在 Mosh 延迟较高时显示本地输入预览。';

  @override
  String get hostFormStartTmux => '连接时启动会话';

  @override
  String get hostFormTmuxSession => '会话名';

  @override
  String get hostFormTmuxDirectory => '启动目录';

  @override
  String get hostFormTmuxPrefix => 'Tmux 前缀';

  @override
  String get hostFormTmuxDirectoryHint => '仅在新建会话时使用；已存在的会话保留原目录。';

  @override
  String get hostFormHostSnippets => '主机片段';

  @override
  String get hostFormHostSnippetsHint => '在该设备的「片段」按键行菜单中显示。隐藏片段适合存密码等机密内容。';

  @override
  String get authPasswordHint => '使用账户密码进行 SSH 登录。';

  @override
  String get authPasswordDetail => '仅使用密码的 SSH 登录方式。';

  @override
  String get authHardwareKey => '硬件密钥';

  @override
  String get authPrivateKeyHint => '使用 PEM 或 OpenSSH 私钥。';

  @override
  String get authHardwareKeyHint => '通过 USB 或 NFC 使用一个或多个安全密钥。';

  @override
  String get authExternal => '外部';

  @override
  String get authExternalHint => '认证由 Conduit 之外处理时使用，不在应用内存放密码或私钥。';

  @override
  String get authHardwareKeyDetail =>
      '为你持有的每个安全密钥添加 OpenSSH *_sk 存根。连接时，Conduit 会要求你用当前接入的密钥通过 USB 或 NFC 进行签名。';

  @override
  String get hardwareKeysTitle => '硬件密钥';

  @override
  String get hardwareKeysEmpty =>
      '还没有硬件密钥。为该主机要使用的每个安全密钥添加 OpenSSH *_sk 存根，任意一个都能解锁连接。';

  @override
  String hardwareKeysCount(int count) {
    return '硬件密钥（$count）';
  }

  @override
  String get hardwareKeysOptions => '密钥选项';

  @override
  String get hostCardOptions => '设备选项';

  @override
  String get hostCardDuplicate => '复制一份';

  @override
  String get hostCardNewTab => '新标签页';

  @override
  String get hostCardCopyAddress => '复制地址';

  @override
  String get hostCardViewPublicKey => '查看公钥';

  @override
  String get hostKeyPassphraseMismatch => '口令与该密钥不匹配。';

  @override
  String get hostsSearchHint => '搜索设备、主机、标签…';

  @override
  String get hostFormTagsHint => 'production, edge, eu-west…  回车添加';

  @override
  String get hostFormAddTag => '添加标签';

  @override
  String publicKeyCreatedBody(String algorithm) {
    return '新的 $algorithm 密钥已保存在本机。把下方公钥添加到服务器后即可连接。';
  }

  @override
  String get publicKeyInstructions => '把这一行添加到目标主机的 ~/.ssh/authorized_keys 中。';

  @override
  String get publicKeySave => '保存 .pub';

  @override
  String get publicKeyCopied => '公钥已复制到剪贴板';

  @override
  String get publicKeySaved => '公钥已保存';

  @override
  String get publicKeySaveFailed => '无法保存公钥';

  @override
  String get publicKeyPrivateNote => '私钥部分始终留在本机，与你的其他凭据一起存放在系统安全存储中。';

  @override
  String get addHardwareKeyTitle => '添加硬件密钥';

  @override
  String get addHardwareKeyBody =>
      '导入或粘贴 ssh-keygen 为该安全密钥生成的 OpenSSH *_sk 存根，或直接从密钥下载驻留密钥。存根只指向密钥本身，私钥部分始终留在硬件中。';

  @override
  String get addHardwareKeyStubLabel => 'OpenSSH 硬件密钥存根';

  @override
  String get addHardwareKeyStubHint => '导入或粘贴 id_ed25519_sk 或 id_ecdsa_sk 文件。';

  @override
  String get addHardwareKeyPassphrase => '存根口令';

  @override
  String get addHardwareKeyPassphraseHint => '该存根文件已加密。';

  @override
  String get addHardwareKeyLabelHint =>
      '当 Conduit 请求该密钥时显示，例如“5C work”或“NFC backup”。';

  @override
  String get addHardwareKeySubmit => '添加密钥';

  @override
  String get terminalRecallLine => '调出已发送的行';

  @override
  String get terminalVoiceInput => '语音输入';

  @override
  String get terminalComposeHint => '输入一行，回车发送 …';

  @override
  String get terminalNoSessions => '没有打开的会话';

  @override
  String get terminalBackToMachines => '返回设备列表';

  @override
  String get terminalFunctionKeys => '功能键';

  @override
  String get terminalTmuxActions => 'Tmux 操作';

  @override
  String get tmuxActionNewWindow => '新建窗口';

  @override
  String get tmuxActionPreviousWindow => '上一个窗口';

  @override
  String get tmuxActionNextWindow => '下一个窗口';

  @override
  String get tmuxActionWindowList => '窗口列表';

  @override
  String get tmuxActionLastWindow => '切换回上一个窗口';

  @override
  String get tmuxActionRenameWindow => '重命名窗口';

  @override
  String get tmuxActionSplitHorizontal => '水平分屏';

  @override
  String get tmuxActionSplitVertical => '垂直分屏';

  @override
  String get tmuxActionPaneLeft => '光标移到左窗格';

  @override
  String get tmuxActionPaneRight => '光标移到右窗格';

  @override
  String get tmuxActionPaneUp => '光标移到上窗格';

  @override
  String get tmuxActionPaneDown => '光标移到下窗格';

  @override
  String get tmuxActionZoomPane => '窗格最大化';

  @override
  String get tmuxActionCommandPrompt => '命令提示符';

  @override
  String get tmuxActionScrollback => '回滚缓冲';

  @override
  String get tmuxActionClosePane => '关闭窗格';

  @override
  String get tmuxActionCloseWindow => '关闭窗口';

  @override
  String get tmuxActionDetach => '分离会话';

  @override
  String get terminalNoSnippets => '没有保存的片段';

  @override
  String get commonWorking => '处理中…';

  @override
  String get trustedKeysTitle => '已知服务器';

  @override
  String get trustedKeysSubtitle => 'Conduit 之前连接过的服务器。';

  @override
  String get trustedKeysEmpty => '连接主机时会被要求信任其密钥，指纹会显示在这里。';

  @override
  String get trustedKeysEmptyTitle => '还没有已知服务器';

  @override
  String get trustedKeysHostKeys => '主机密钥';

  @override
  String get certAuthoritiesTitle => '证书颁发机构';

  @override
  String get certAuthoritiesHint => '证书由这些机构签名的主机将直接受信任,无需确认。';

  @override
  String get certAuthoritiesAdd => '添加证书颁发机构';

  @override
  String get certAuthoritiesAddBody =>
      '粘贴 known_hosts 中的 @cert-authority 行,每行一个。';

  @override
  String get certAuthoritiesRemoveTitle => '移除证书颁发机构?';

  @override
  String get certAuthoritiesRemoveBody => '由它签名的主机将再次要求你信任其自身的密钥。';

  @override
  String get trustedKeysForgetTitle => '忘记已信任的密钥？';

  @override
  String get hostKeyPreviouslyTrusted => '之前信任的是：';

  @override
  String trustedKeysForgetBody(String host, int port) {
    return '下次连接到 $host:$port 时会重新询问。';
  }

  @override
  String get hostKeyChangedTitle => '主机密钥已变更';

  @override
  String get hostKeyTrustTitle => '信任该主机？';

  @override
  String get hostKeyTrustNew => '信任新密钥';

  @override
  String hostKeyUnknownBody(String host, int port) {
    return 'Conduit 之前从未连接过 $host:$port。请确认该指纹与服务器报告的指纹一致（例如 `ssh-keygen -E md5 -lf <key>`）。';
  }

  @override
  String hostKeyMismatchBody(String host, int port) {
    return '服务器 $host:$port 出示的密钥与你之前信任的不同。这可能意味着中间人攻击，也可能是服务器正常更换了密钥。';
  }

  @override
  String get keyChecking => '正在检查密钥…';

  @override
  String get keyCheckingPassphrase => '正在检查口令…';

  @override
  String get localShellReadyBody => '打开一个 Shell，或同时运行多个会话。';

  @override
  String localShellUpdateHint(String command) {
    return '在 Shell 内用  $command  更新软件包。 ';
  }

  @override
  String get sftpConnecting => '正在连接 SSH 服务器…';

  @override
  String get sftpAuthenticating => '正在进行 SSH 身份验证并验证主机密钥…';

  @override
  String get sftpStartingSubsystem => '正在启动 SFTP 子系统…';

  @override
  String get sftpResolvingDirectory => '正在解析起始目录…';

  @override
  String get sftpReadingDirectory => '正在读取目录…';

  @override
  String sftpTimeoutAtStage(int seconds, String stage) {
    return '等待 $seconds 秒后仍未收到响应。\n最后步骤：$stage\n请检查服务器和网络，然后重试。';
  }

  @override
  String get sftpOpening => '正在打开文件…';

  @override
  String get sftpOpenFailed => '无法打开文件';

  @override
  String get sftpEmptyTitle => '空文件夹';

  @override
  String get sftpEmptyBody => '上传文件或新建文件夹即可开始。';

  @override
  String get sftpNewFolder => '新建文件夹';

  @override
  String get sftpFolderName => '文件夹名';

  @override
  String get sftpNewName => '新名称';

  @override
  String get sftpItemOptions => '项目选项';

  @override
  String get sftpSearchFolder => '搜索文件夹';

  @override
  String get sftpClearSearch => '清除搜索';

  @override
  String get sftpSortFiles => '排序文件';

  @override
  String get sftpSortModified => '修改时间';

  @override
  String get sftpSortSize => '大小';

  @override
  String get sftpSortType => '类型';

  @override
  String get sftpKindFolder => '文件夹';

  @override
  String get sftpKindFile => '文件';

  @override
  String get sftpUploading => '正在上传';

  @override
  String get sftpDownloading => '正在下载';

  @override
  String sftpDeleteBody(String name) {
    return '“$name”将从服务器上移除。';
  }

  @override
  String sftpItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项',
    );
    return '$_temp0';
  }

  @override
  String sftpFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件夹',
    );
    return '$_temp0';
  }

  @override
  String sftpFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件',
    );
    return '$_temp0';
  }

  @override
  String get snippetAdd => '添加片段';

  @override
  String get snippetEdit => '编辑片段';

  @override
  String get snippetCommandLabel => '命令或文本';

  @override
  String get snippetSendEnter => '片段后发送回车';

  @override
  String get snippetHidden => '隐藏片段';

  @override
  String get snippetHiddenHint => '用于密码等机密内容。';

  @override
  String get snippetEmpty => '没有保存的片段。';

  @override
  String get backupBody => '备份包含外观、终端设置、已保存的设备、排序及已知服务器。';

  @override
  String get backupExportPlain => '导出（不含密钥）';

  @override
  String get backupExportPlainHint => '会移除密码与私钥材料。';

  @override
  String get backupExportEncrypted => '导出（含密钥，加密）';

  @override
  String get backupExportEncryptedHint => '凭据由备份密码保护。';

  @override
  String get backupImport => '导入备份';

  @override
  String get backupImportHint => '导入的设备会合并到本机。';

  @override
  String get backupPassword => '备份密码';

  @override
  String get backupEnterPassword => '输入密码';

  @override
  String get backupConfirmPassword => '确认密码';

  @override
  String get backupShowPassword => '显示密码';

  @override
  String get backupHidePassword => '隐藏密码';

  @override
  String get backupPasswordHint => '至少 12 个字符，且至少包含小写字母、大写字母、数字、符号中的三类。';

  @override
  String get lockSubtitle => '私密 SSH 工作区，本地保护。';

  @override
  String get lockFooter => '加密的 SSH 会话 • 零云同步';

  @override
  String get lockContinueWithoutAuth => '跳过验证继续';

  @override
  String get lockNoticeNotConfigured => '未配置设备认证。请设置屏幕锁以保护已保存的主机。';

  @override
  String get lockNoticeCancelled => '认证已取消。';

  @override
  String get lockNoticeUnavailable => '此设备无法使用设备认证。设置屏幕锁可获得更好的保护。';

  @override
  String get localShellNew => '新建本地 Shell';

  @override
  String get localShellRenameTitle => '重命名 Shell';

  @override
  String get localShellNewSession => '新建会话';

  @override
  String get localShellIncompleteTitle => '设置未完成';

  @override
  String get localShellResumeInstall => '继续安装';

  @override
  String get localShellChecking => '正在检查本地 Shell…';

  @override
  String get localShellHint => '在本机运行命令，无需服务器。';

  @override
  String get localShellSetUp => '设置本地 Shell';

  @override
  String get localShellNameHint => '显示在主界面与终端标签页中。';

  @override
  String get localShellSetupTitle => '在手机上运行 Linux';

  @override
  String get localShellSetupBody =>
      '通过 proot 在本机运行的完整 Linux 用户空间——无需服务器，也不需要 root。选择发行版即可，可创建任意多个 Shell，包括同一发行版的多个实例。';

  @override
  String get localShellSetupCaption => 'Arch、Debian、Ubuntu、Alpine 等';

  @override
  String get localShellInstallHint => '镜像只需下载一次并解压到本机，建议使用 Wi-Fi。';

  @override
  String get localShellLicensesBody =>
      '本地 Shell 基于 proot 与经 Termux 打包的根文件系统镜像，由各上游发行版维护。Conduit 按其各自的开源许可再分发这些内置工具。';

  @override
  String get localShellStageUnpacking => '正在解压根文件系统…（可能需要几分钟）';

  @override
  String get localShellStageConfiguring => '正在执行首次设置…';

  @override
  String localShellStageDownloading(String distro) {
    return '正在下载 $distro…';
  }

  @override
  String localShellReinstallTitle(String name) {
    return '重新安装 $name？';
  }

  @override
  String localShellRemoveTitle(String name) {
    return '移除 $name？';
  }

  @override
  String localShellReadyTitle(String distro) {
    return '$distro 已就绪';
  }

  @override
  String localShellSettingUp(String distro) {
    return '正在设置 $distro';
  }

  @override
  String localShellRemoveBody(String name) {
    return '这会删除该环境及其中的全部内容。所有已打开的 $name 标签页会先被关闭，其他 Shell 不受影响。';
  }

  @override
  String localShellReinstallBody(String name) {
    return '这会清空该环境（包括你安装的所有软件包）并重新下载镜像。所有已打开的 $name 标签页会先被关闭。';
  }

  @override
  String localShellInstallWithSize(String size) {
    return '安装 · $size';
  }

  @override
  String localShellDownloadWithSize(String size) {
    return '下载 $size';
  }

  @override
  String get commonUnknown => '未知';

  @override
  String get commonRequired => '必填';

  @override
  String get brandTagline => 'SSH 工作区';

  @override
  String get terminalFontSystemMonospace => '系统等宽';

  @override
  String get terminalFontNerdFont => 'Nerd 字体';

  @override
  String get terminalEnterCr => '回车';

  @override
  String get terminalEnterLf => '换行';

  @override
  String get terminalEnterCrlf => '回车 + 换行';

  @override
  String get hostsEmptyBody => '添加一台 SSH 或 Mosh 服务器，Conduit 会把凭据保存在本机的安全存储中。';

  @override
  String get hostsSortLastConnected => '最近连接';

  @override
  String get hostsSortAdded => '添加时间';

  @override
  String get hostsSortManual => '手动';

  @override
  String get publicKeyCreatedTitle => '密钥已创建';

  @override
  String get publicKeyTitle => '公钥';

  @override
  String get authExternalBody => '由 SSH 服务器自行认证，不在本机保存任何凭据。';

  @override
  String hardwareKeyItemTitle(int index) {
    return '硬件密钥 $index';
  }

  @override
  String get hostCardJustNow => '刚刚';

  @override
  String hostCardMinutesAgo(int count) {
    return '$count 分钟前';
  }

  @override
  String hostCardHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String hostCardDaysAgo(int count) {
    return '$count 天前';
  }

  @override
  String hostCardMonthsAgo(int count) {
    return '$count 个月前';
  }

  @override
  String get hostFormConnectionHint => '该设备的访问地址。';

  @override
  String get hostFormAuthenticationHint => '凭据存放在系统安全存储中。';

  @override
  String get hostFormAdvancedHint => '可选的标签与连接超时设置。';

  @override
  String get sshKeyEncryptedHint => '该密钥已加密，请在下方填入口令解锁。';

  @override
  String get addHardwareKeyNormalKey => '这是普通私钥，请改用「私钥」方式。';

  @override
  String get addHardwareKeyNotStub =>
      '无法识别为 OpenSSH 安全密钥存根（id_ed25519_sk 或 id_ecdsa_sk）。';

  @override
  String get addHardwareKeyDuplicate => '该密钥已添加到此主机。';

  @override
  String get addHardwareKeyNotTextStub => '该文件不是文本格式的安全密钥存根。';

  @override
  String get commonFilePickerFailed => '无法打开文件选择器。';

  @override
  String get commonFileReadFailed => '无法读取该文件。';

  @override
  String hostFormImported(String name) {
    return '已导入 $name';
  }

  @override
  String get hostFormGenerateFailed => '无法生成密钥。';

  @override
  String get hostFormNeedHardwareKey => '请至少添加一个硬件密钥。';

  @override
  String get hostFormEnterKeyPassphrase => '请填入口令以解锁密钥。';

  @override
  String get hostFormInvalidPrivateKey => '请使用有效的 PEM 或 OpenSSH 私钥。';

  @override
  String get hostFormStubUseHardwareKey => '这是硬件密钥存根，请改选「硬件密钥」。';

  @override
  String get hostFormNotTextKey => '该文件不是文本格式的私钥。';

  @override
  String get hostFormNotPrivateKey => '该文件不是可识别的私钥。';

  @override
  String get hostFormInvalidPort => '请填写 1-65535 之间的端口，或「低:高」范围。';

  @override
  String sftpNoMatchQuery(String query) {
    return '该文件夹中没有与“$query”匹配的内容。';
  }

  @override
  String get sftpCopiedPath => '已复制路径';

  @override
  String sftpSavedTar(String name) {
    return '已保存 $name.tar';
  }

  @override
  String sftpSavedFile(String name) {
    return '已保存 $name';
  }

  @override
  String sftpUploadedFile(String name) {
    return '已上传 $name';
  }

  @override
  String get sftpFileUnreadable => '其中有一个文件无法读取。';

  @override
  String sftpUploadedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已上传 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String sftpDeleteTitle(String kind) {
    return '删除$kind？';
  }

  @override
  String sftpVisibleOfTotal(int visible, int total) {
    return '共 $total 项，显示 $visible 项';
  }

  @override
  String sftpCountsSummary(String item, String folders, String files) {
    return '$item  ·  $folders  ·  $files';
  }

  @override
  String sftpTransferProgress(String action, String name) {
    return '$action $name';
  }

  @override
  String snippetWithEnter(String text) {
    return '$text + 回车';
  }

  @override
  String get localShellFullBuildOnly => '仅完整版可用';

  @override
  String get localShellPermissionNeeded => '需要权限';

  @override
  String get localShellMountHint => '授予文件访问权限，才能把手机存储挂载到 /mnt/android。';

  @override
  String get localShellMountUnavailable => '手机存储挂载仅在完整版中可用。';

  @override
  String get localShellSetupFailedBody => '设置过程中出现错误。';

  @override
  String get localShellErrorDownload => '下载失败';

  @override
  String get localShellErrorStorage => '存储空间不足';

  @override
  String get localShellErrorCorrupt => '下载文件已损坏';

  @override
  String get localShellErrorUnpack => '无法解压镜像';

  @override
  String get localShellErrorConfigure => '配置失败';

  @override
  String get localShellErrorUnavailable => '该设备不支持';

  @override
  String get localShellErrorGeneric => '设置失败';

  @override
  String get localShellIncompleteBody => '该 Shell 已添加，但镜像未安装完成。可继续安装，或将其移除。';

  @override
  String localShellStatusDownloading(String percent) {
    return '正在下载… $percent%';
  }

  @override
  String get localShellStatusUnpacking => '正在解压…';

  @override
  String get localShellStatusConfiguring => '正在配置…';

  @override
  String get localShellStatusFailed => '设置失败 - 点击重试';

  @override
  String localShellStatusChecking(String distro) {
    return '$distro · 检查中…';
  }

  @override
  String localShellStatusIncomplete(String distro) {
    return '$distro · 设置未完成，点击继续';
  }

  @override
  String localShellStatusReady(String distro, String size) {
    return '$distro · $size';
  }

  @override
  String get backupExportCancelled => '已取消导出。';

  @override
  String get backupExported => '备份已导出。';

  @override
  String get backupImportCancelled => '已取消导入。';

  @override
  String backupImported(int hosts, int keys) {
    return '已导入 $hosts 台设备和 $keys 个已知服务器密钥。';
  }

  @override
  String backupFailed(String error) {
    return '备份失败：$error';
  }

  @override
  String get backupPasswordMismatch => '两次输入的密码不一致。';

  @override
  String get backupPasswordRequired => '请输入备份密码。';

  @override
  String get lockAuthReason => '解锁 Conduit 以访问已保存的 SSH 设备。';

  @override
  String get lockAuthTitle => '需要验证身份';

  @override
  String get lockAuthHint => '验证身份';

  @override
  String get appearanceSectionMode => '模式';

  @override
  String get appearanceSectionTerminal => '终端';

  @override
  String get appearanceSectionHome => '主页';

  @override
  String get appearanceSectionBackup => '备份';

  @override
  String get appearanceSectionPalette => '配色';

  @override
  String get labelDevice => '设备';

  @override
  String get terminalSnippetGroupGlobal => '全局';

  @override
  String securityKeyPinAttemptsRemaining(int count) {
    return '还可尝试 $count 次。';
  }

  @override
  String get localShellErrorNotInstalled => '本地 Shell 尚未安装。';

  @override
  String get localShellErrorAndroidOnly => '本地 Shell 仅在 Android 上可用。';

  @override
  String get localShellErrorArm64Only => '本地 Shell 需要 64 位 ARM（arm64-v8a）设备。';

  @override
  String get localShellErrorChecksumFailed => '下载的归档文件未通过校验和验证。';

  @override
  String localShellErrorHttpStatus(String status) {
    return 'HTTP 状态异常：$status';
  }

  @override
  String get localShellErrorLowDisk => '设备存储空间不足。';

  @override
  String localShellErrorProotLaunch(String error) {
    return '无法启动 proot/tar：$error';
  }

  @override
  String localShellErrorTarExit(String code, String stderr) {
    return 'tar 退出码 $code：$stderr';
  }

  @override
  String localShellErrorFirstBootLaunch(String error) {
    return '无法启动首次配置 Shell：$error';
  }

  @override
  String localShellErrorFirstBootExit(String code, String stderr) {
    return '首次配置退出码 $code：$stderr';
  }

  @override
  String get localShellErrorStartFailed => '无法启动本地 Shell。';

  @override
  String get localShellErrorSessionClosed => '本地 Shell 会话已关闭。';

  @override
  String get hostsErrorNotAList => '设备列表格式异常。';

  @override
  String get hostsErrorUnreadable => '无法读取已保存的设备。';

  @override
  String get sftpErrorNotConnected => '未连接。';

  @override
  String get sftpErrorTransferInProgress => '已有传输任务正在进行。';

  @override
  String sftpErrorUploadFailed(String name) {
    return '无法上传 $name。';
  }

  @override
  String sftpErrorOpenFailed(String endpoint) {
    return '无法打开 $endpoint 上的文件。';
  }

  @override
  String sftpErrorPathTooLong(String path) {
    return '路径过长，无法归档：$path';
  }

  @override
  String terminalErrorConnectFailed(String endpoint) {
    return '无法连接到 $endpoint。';
  }

  @override
  String get terminalErrorSessionClosed => 'SSH 会话已关闭。';

  @override
  String terminalErrorMoshStartFailed(String endpoint) {
    return '无法在 $endpoint 上启动 Mosh 会话。';
  }

  @override
  String get terminalErrorMoshStartupTimeout => '等待 mosh-server 启动超时。';

  @override
  String get terminalErrorMoshSessionClosed => 'Mosh 会话已关闭。';

  @override
  String terminalStarting(String name) {
    return '正在启动 $name…';
  }

  @override
  String terminalConnecting(String endpoint) {
    return '正在连接到 $endpoint…';
  }

  @override
  String terminalBannerLink(String host) {
    return '$host 发送了一个链接';
  }

  @override
  String get actionOpen => '打开';

  @override
  String get terminalLinkCopied => '链接已复制';

  @override
  String get terminalShellExited => 'Shell 已退出。';

  @override
  String get terminalConnectionClosed => '连接已关闭。';

  @override
  String terminalConnectionFailed(String error) {
    return '连接失败：$error';
  }

  @override
  String get sshErrorKeyNotUsable => '出示的安全密钥中不包含此设备可用的密钥。';

  @override
  String get sshErrorAuthRejected => 'SSH 服务器拒绝了所配置的凭据。';

  @override
  String get sshErrorAuthAborted => 'SSH 认证在完成前被中止。';

  @override
  String sshErrorHandshakeFailed(String message) {
    return 'SSH 握手失败：$message';
  }

  @override
  String get ctapErrorPinInvalid => '安全密钥 PIN 不正确。';

  @override
  String get ctapErrorPinBlocked => '安全密钥 PIN 已被锁定。重置密钥的 FIDO 应用后方可再次使用。';

  @override
  String get ctapErrorPinAuthBlocked => '安全密钥暂时自我锁定。请将其移离手机（或拔出）几秒钟，然后重新出示。';

  @override
  String get ctapErrorPinNotSet => '此安全密钥需要先设置 FIDO2 PIN 才能使用。';

  @override
  String get ctapErrorPuatRequired => '此安全密钥需要 PIN 或用户验证。';

  @override
  String get ctapErrorTouchTimeout => '安全密钥触摸超时。';

  @override
  String get ctapErrorUpRequired => '需要触摸安全密钥。';

  @override
  String get ctapErrorCancelled => '安全密钥认证已取消。';

  @override
  String get ctapErrorNoCredentials => '此安全密钥中没有该 SSH 密钥桩对应的凭据。';

  @override
  String get ctapErrorPinAuthInvalid => '安全密钥拒绝了 PIN 认证数据。';

  @override
  String get ctapErrorInvalidOption => '安全密钥拒绝了请求的验证方式。';

  @override
  String get ctapErrorUnauthorizedPermission => '安全密钥拒绝了请求的认证权限。';

  @override
  String ctapErrorGeneric(String status) {
    return '安全密钥失败，CTAP 状态：$status。';
  }

  @override
  String get securityKeyPermissionDenied => 'USB 安全密钥权限被拒绝。';

  @override
  String get securityKeyNfcTimeout => 'NFC 提示超时，未能读取安全密钥。';

  @override
  String get securityKeyNfcInterrupted => 'NFC 安全密钥读取被中断。请保持密钥不动后重试。';

  @override
  String securityKeyOperationFailed(String code) {
    return '安全密钥操作失败：$code。';
  }

  @override
  String get sshErrorPrivateKeyUnreadable => '无法加载私钥。';

  @override
  String get sshErrorKeyUseDenied => '此密钥每次使用前都需要批准，而本次使用未获批准。';

  @override
  String get sshErrorNoHardwareKeys => '请为此设备至少添加一个硬件密钥。';

  @override
  String hardwareKeyFallbackName(String index) {
    return '硬件密钥 $index';
  }

  @override
  String sshErrorHardwareKeyUnreadable(String label) {
    return '无法加载硬件密钥「$label」。';
  }

  @override
  String sshErrorHardwareKeyNeedsStub(String label) {
    return '硬件密钥「$label」需要 OpenSSH 安全密钥桩（id_ed25519_sk 或 id_ecdsa_sk），而不是普通私钥。';
  }

  @override
  String get backupErrorRootNotObject => '备份根节点不是对象。';

  @override
  String get backupErrorNotConduit => '这看起来不是 Conduit 的备份文件。';

  @override
  String get backupErrorFormatUnsupported => '不支持此备份格式。';

  @override
  String get backupErrorPasswordWrong => '密码错误，或备份内容已发生变化。';

  @override
  String get backupErrorPayloadInvalid => '加密备份内容无效。';

  @override
  String get backupErrorPayloadMissing => '备份内容缺失。';

  @override
  String get backupErrorEncryptedUnsupported => '不支持此加密备份。';

  @override
  String get backupErrorEncryptedInvalid => '此加密备份无效。';

  @override
  String get backupPasswordRuleLength => '至少使用 12 个字符。';

  @override
  String get backupPasswordRuleSpaces => '请去掉开头或结尾的空格。';

  @override
  String get backupPasswordRuleClasses => '小写字母、大写字母、数字、符号中至少包含三类。';

  @override
  String securityKeyNotSelectedKey(String label) {
    return '「$label」不是所选的安全密钥。';
  }

  @override
  String get securityKeyAccepted => '硬件密钥已接受。';

  @override
  String get securityKeyEnterPin => '请输入此安全密钥的 PIN。';

  @override
  String get securityKeyPinIncorrectRetry => '安全密钥 PIN 不正确，请重试。';

  @override
  String securityKeyNotOnPresented(String label) {
    return '出示的安全密钥中没有「$label」。';
  }

  @override
  String get securityKeySelectionCancelled => '安全密钥选择已取消。';

  @override
  String securityKeyUsing(String label) {
    return '正在使用安全密钥「$label」。';
  }

  @override
  String securityKeyWaitingForAny(String count) {
    return '正在等待通过 USB 或 NFC 连接硬件密钥。已注册的 $count 个密钥中任意一个均可…';
  }

  @override
  String get securityKeyWaitingForKey => '正在等待通过 USB 或 NFC 连接硬件密钥…';

  @override
  String securityKeySwitchingTo(String label) {
    return '此安全密钥包含「$label」，正在切换…';
  }

  @override
  String get securityKeyHoldsNoSaved => '此安全密钥中没有为该设备保存的任何密钥。';

  @override
  String securityKeyNotOnThisKey(String label) {
    return '此安全密钥中没有「$label」。';
  }

  @override
  String securityKeyHoldsKeyPresentInstead(String label) {
    return '该安全密钥中没有「$label」。请改出示「$label」。';
  }

  @override
  String get securityKeyPinRequired => '需要安全密钥 PIN。';

  @override
  String get securityKeyPinRequiredShort => '需要安全密钥 PIN。';

  @override
  String get securityKeyPinEntryCancelled => '安全密钥 PIN 输入已取消。';

  @override
  String get securityKeyPinAccepted => '安全密钥 PIN 已接受。';

  @override
  String get securityKeyPinUnverified => '无法验证安全密钥 PIN。';

  @override
  String get securityKeyPinProtocolUnsupported => '不支持的安全密钥 PIN 协议。';

  @override
  String get securityKeyTouchUsb => '请触摸您的 USB 安全密钥。';

  @override
  String get securityKeyHoldNfc => '请将 NFC 安全密钥持续贴近手机。';

  @override
  String get securityKeyTouchOrHold => '请触摸 USB 密钥，或将 NFC 密钥贴近手机。';

  @override
  String get securityKeyHoldNearPhone => '请将安全密钥贴近手机。';

  @override
  String get securityKeySigningFailed => '安全密钥签名失败。';

  @override
  String get securityKeyAppletSelectFailed => 'FIDO 小程序选择失败。';

  @override
  String get securityKeyCommandFailed => 'FIDO 命令失败。';

  @override
  String get securityKeyResponseTooShort => 'FIDO 响应过短。';

  @override
  String securityKeyEmptyApdu(String message) {
    return '$message APDU 响应为空。';
  }

  @override
  String securityKeyApduStatus(String message, String sw) {
    return '$message APDU 状态 $sw。';
  }

  @override
  String get securityKeyUsbAndroidOnly => 'USB 安全密钥仅在 Android 上受支持。';

  @override
  String get securityKeyUsbEmptyResponse => 'USB 安全密钥返回了空响应。';

  @override
  String get securityKeyAuthenticatorDataShort => '认证器数据过短。';

  @override
  String get securityKeyMalformedSignature => 'DER ECDSA 签名格式错误。';

  @override
  String securityKeyNotHoldLabel(String label) {
    return '出示的安全密钥中没有「$label」。';
  }

  @override
  String get securityKeyNfcRetrying => 'NFC 读取被中断。请保持密钥贴近手机不动，正在重试…';

  @override
  String get supportButton => '支持 Conduit';
}
