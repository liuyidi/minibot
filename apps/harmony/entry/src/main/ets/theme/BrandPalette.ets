/** Mini brand palette — mirrors Android BrandPalette / iOS BrandPalette. */

export class BrandPalette {
  text: ResourceColor;
  heading: ResourceColor;
  textSecondary: ResourceColor;
  background: ResourceColor;
  card: ResourceColor;
  border: ResourceColor;
  icon: ResourceColor;
  tabIconDefault: ResourceColor;
  tabIconSelected: ResourceColor;
  userBubble: ResourceColor;
  userBubbleText: ResourceColor;
  primary: ResourceColor;
  onPrimary: ResourceColor;
  muted: ResourceColor;
  gray: ResourceColor;
  lightGray: ResourceColor;
  green: ResourceColor;
  lightGreen: ResourceColor;
  red: ResourceColor;
  yellow: ResourceColor;

  constructor(
    text: ResourceColor,
    heading: ResourceColor,
    textSecondary: ResourceColor,
    background: ResourceColor,
    card: ResourceColor,
    border: ResourceColor,
    icon: ResourceColor,
    tabIconDefault: ResourceColor,
    tabIconSelected: ResourceColor,
    userBubble: ResourceColor,
    userBubbleText: ResourceColor,
    primary: ResourceColor,
    onPrimary: ResourceColor,
    muted: ResourceColor,
    gray: ResourceColor,
    lightGray: ResourceColor,
    green: ResourceColor,
    lightGreen: ResourceColor,
    red: ResourceColor,
    yellow: ResourceColor,
  ) {
    this.text = text;
    this.heading = heading;
    this.textSecondary = textSecondary;
    this.background = background;
    this.card = card;
    this.border = border;
    this.icon = icon;
    this.tabIconDefault = tabIconDefault;
    this.tabIconSelected = tabIconSelected;
    this.userBubble = userBubble;
    this.userBubbleText = userBubbleText;
    this.primary = primary;
    this.onPrimary = onPrimary;
    this.muted = muted;
    this.gray = gray;
    this.lightGray = lightGray;
    this.green = green;
    this.lightGreen = lightGreen;
    this.red = red;
    this.yellow = yellow;
  }

  static Light: BrandPalette = new BrandPalette(
    '#FF080808', '#FF080808', '#FF666666', '#FFFFFFFF', '#FFFFFFFF', '#FFDEDEDE',
    '#FF8A8A8A', '#FF8A8A8A', '#FF080808', '#FFF5F5F5', '#FF080808',
    '#FF080808', '#FFFFFFFF', '#FF666666', '#FF8A8A8A', '#FFEEEEEE',
    '#FF027A48', '#FFECFDF3', '#FFB42318', '#FFB54708',
  );

  static Dark: BrandPalette = new BrandPalette(
    '#FFF5F5F5', '#FFF5F5F5', '#FFA3A3A3', '#FF080808', '#FF141414', '#FF2A2A2A',
    '#FF8A8A8A', '#FF8A8A8A', '#FFF5F5F5', '#FF141414', '#FFF5F5F5',
    '#FFF5F5F5', '#FF080808', '#FFA3A3A3', '#FF8A8A8A', '#FF1F1F1F',
    '#FF32D583', '#FF0F2A1C', '#FFF97066', '#FFFDB022',
  );

  static ClaudeLight: BrandPalette = new BrandPalette(
    '#FF141413', '#FF141413', '#E63D3D3A', '#FFFAF9F5', '#FFFFFFFF', '#261F1E1D',
    '#FF73726C', '#D973726C', '#FFC96442', '#FFE8E6DC', '#FF141413',
    '#FFC96442', '#FFFFFFFF', '#FF73726C', '#B33D3D3A', '#141F1E1D',
    '#FF265B19', '#FFE9F1DC', '#FF7F2C28', '#FF5A4815',
  );

  static ClaudeDark: BrandPalette = new BrandPalette(
    '#FFFAF9F5', '#FFFAF9F5', '#FFC2C0B6', '#FF141413', '#FF1F1E1D', '#1FFAF9F5',
    '#FFA3A29A', '#FFA3A29A', '#FFC96442', '#FF2A2926', '#FFFAF9F5',
    '#FFC96442', '#FFFFFFFF', '#FFA3A29A', '#FFA3A29A', '#FF2A2926',
    '#FF9BCF87', '#FF1C2A18', '#FFE07A74', '#FFE0C06A',
  );

  static CodexLight: BrandPalette = new BrandPalette(
    '#FF1A1C1F', '#FF1A1C1F', '#B31A1C1F', '#FFFFFFFF', '#FFF6F6F6', '#141A1C1F',
    '#8C1A1C1F', '#731A1C1F', '#FF1A1C1F', '#FFF4F4F4', '#FF1A1C1F',
    '#FF1A1C1F', '#FFFFFFFF', '#FF6B7280', '#8C1A1C1F', '#141A1C1F',
    '#FF40C977', '#FFDBFFCB', '#FFFA423E', '#FFD29922',
  );

  static CodexDark: BrandPalette = new BrandPalette(
    '#FFFFFFFF', '#FFFFFFFF', '#B3FFFFFF', '#FF0D0E10', '#FF1A1C1F', '#1AFFFFFF',
    '#8CFFFFFF', '#73FFFFFF', '#FFFFFFFF', '#FF2A2C30', '#FFFFFFFF',
    '#FFFFFFFF', '#FF0D0E10', '#FF9CA3AF', '#8CFFFFFF', '#FF2A2C30',
    '#FF40C977', '#FF14301F', '#FFFA423E', '#FFD29922',
  );
}
