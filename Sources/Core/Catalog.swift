import Foundation

// MARK: - Card catalog

enum Catalog {
    static let characters: [CardDef] = [
        CardDef(id: "c.swat", name: "斯沃特", kind: .character, faction: .guardian, atk: 3, hp: 15, trait: .shield),
        CardDef(id: "c.seth", name: "赛斯", kind: .character, faction: .guardian, atk: 2, hp: 17, trait: .thorns),
        CardDef(id: "c.guan", name: "关小羽", kind: .character, faction: .guardian, atk: 4, hp: 11, trait: .pierce),
        CardDef(id: "c.baisha", name: "白鲨", kind: .character, faction: .guardian, atk: 3, hp: 13, trait: .heal),
        CardDef(id: "c.lan", name: "兰", kind: .character, faction: .guardian, atk: 5, hp: 9, trait: .rapid),

        CardDef(id: "c.phantom", name: "幻影", kind: .character, faction: .infiltrator, atk: 5, hp: 8, trait: .dodge),
        CardDef(id: "c.wasp", name: "毒蜂", kind: .character, faction: .infiltrator, atk: 4, hp: 9, trait: .execute),
        CardDef(id: "c.blackwolf", name: "黑狼", kind: .character, faction: .infiltrator, atk: 6, hp: 7, trait: .pierce),
        CardDef(id: "c.nightrose", name: "夜玫瑰", kind: .character, faction: .infiltrator, atk: 4, hp: 10, trait: .lastWord),
        CardDef(id: "c.blade", name: "刀锋", kind: .character, faction: .infiltrator, atk: 4, hp: 11, trait: .income),

        CardDef(id: "c.hulk", name: "绿巨人", kind: .character, faction: .ghost, atk: 5, hp: 14, trait: .summon),
        CardDef(id: "c.ghosthunter", name: "幽灵猎手", kind: .character, faction: .ghost, atk: 4, hp: 10, trait: .dodge),
        CardDef(id: "c.soul", name: "灵魂武者", kind: .character, faction: .ghost, atk: 3, hp: 13, trait: .drain),
        CardDef(id: "c.mutant", name: "变异体", kind: .character, faction: .ghost, atk: 4, hp: 15, trait: .thorns),

        CardDef(id: "c.fox", name: "灵狐", kind: .character, faction: .intel, atk: 3, hp: 11, trait: .income),
        CardDef(id: "c.foxhunter", name: "猎狐者", kind: .character, faction: .intel, atk: 4, hp: 10, trait: .heal),
        CardDef(id: "c.mandala", name: "曼陀罗", kind: .character, faction: .intel, atk: 4, hp: 12, trait: .lastWord),
        CardDef(id: "c.shadow", name: "暗影", kind: .character, faction: .intel, atk: 5, hp: 9, trait: .rapid),

        CardDef(id: "c.judge", name: "审判者", kind: .character, faction: .eye, atk: 6, hp: 11, trait: .execute),
        CardDef(id: "c.seraph", name: "炽天使", kind: .character, faction: .eye, atk: 4, hp: 12, trait: .heal),
        CardDef(id: "c.arbiter", name: "裁决者", kind: .character, faction: .eye, atk: 5, hp: 10, trait: .pierce),
        CardDef(id: "c.light", name: "圣光", kind: .character, faction: .eye, atk: 3, hp: 14, trait: .shield)
    ]

    static let tokens: [CardDef] = [
        CardDef(id: "t.terminator", name: "钢铁终结者", kind: .character, faction: .ghost, atk: 6, hp: 16, trait: .pierce, tokenOnly: true)
    ]

    static let weapons: [CardDef] = [
        CardDef(id: "w.m4", name: "M4A1-雷神", kind: .weapon, atk: 3, trait: .quick),
        CardDef(id: "w.ak47", name: "AK47-火麒麟", kind: .weapon, atk: 4, trait: .growth),
        CardDef(id: "w.awm", name: "AWM-无影", kind: .weapon, atk: 3, trait: .pierce),
        CardDef(id: "w.knife", name: "尼泊尔军刀", kind: .weapon, atk: 2, trait: .rapid),
        CardDef(id: "w.deagle", name: "沙鹰-修罗", kind: .weapon, atk: 2, trait: .execute),
        CardDef(id: "w.gatling", name: "加特林-炼狱", kind: .weapon, atk: 5),
        CardDef(id: "w.shovel", name: "军用铁锹", kind: .weapon, atk: 1, hp: 4),
        CardDef(id: "w.eye", name: "毁灭之眼", kind: .weapon, atk: 4, trait: .lastWord)
    ]

    static let items: [CardDef] = [
        CardDef(id: "i.vest", name: "高级防弹衣", kind: .item, armor: 3),
        CardDef(id: "i.helmet", name: "防弹头盔", kind: .item, armor: 2, hp: 5),
        CardDef(id: "i.backpack", name: "战术背包", kind: .item, hp: 8),
        CardDef(id: "i.mag", name: "快速弹匣", kind: .item, atk: 1, trait: .rapid),
        CardDef(id: "i.medkit", name: "医疗包", kind: .item, hp: 12),
        CardDef(id: "i.shieldgen", name: "护盾发生器", kind: .item, shield: 5),
        CardDef(id: "i.chip", name: "强化芯片", kind: .item, atk: 2, hp: 4)
    ]

    static let throwables: [CardDef] = [
        CardDef(id: "t.grenade", name: "破片手雷", kind: .throwable, atk: 1, throwEffect: .grenade),
        CardDef(id: "t.flash", name: "闪光弹", kind: .throwable, throwEffect: .flash),
        CardDef(id: "t.smoke", name: "烟雾弹", kind: .throwable, armor: 3, throwEffect: .smoke),
        CardDef(id: "t.molotov", name: "燃烧瓶", kind: .throwable, atk: 1, throwEffect: .molotov),
        CardDef(id: "t.c4", name: "C4炸弹", kind: .throwable, atk: 2, throwEffect: .c4),
        CardDef(id: "t.shock", name: "震撼弹", kind: .throwable, throwEffect: .shock)
    ]

    static let consumables: [CardDef] = [
        CardDef(id: "x.gold", name: "金币袋", kind: .consumable, consumable: .gold),
        CardDef(id: "x.serum", name: "强化血清", kind: .consumable, consumable: .atk),
        CardDef(id: "x.manual", name: "战术手册", kind: .consumable, consumable: .hp),
        CardDef(id: "x.copy", name: "复制卡", kind: .consumable, consumable: .copy),
        CardDef(id: "x.reroll", name: "刷新券", kind: .consumable, consumable: .reroll),
        CardDef(id: "x.supply", name: "补给箱", kind: .consumable, consumable: .supply)
    ]

    static let all: [CardDef] = characters + tokens + weapons + items + throwables + consumables

    static let byID: [String: CardDef] = {
        var table: [String: CardDef] = [:]
        for card in all {
            table[card.id] = card
        }
        return table
    }()

    static func def(_ id: String) -> CardDef {
        byID[id] ?? characters[0]
    }

    static func isCharacter(_ id: String) -> Bool {
        def(id).kind == .character
    }

    static func pool(for kind: CardKind) -> [CardDef] {
        switch kind {
        case .character: return characters
        case .weapon: return weapons
        case .item: return items
        case .throwable: return throwables
        case .consumable: return consumables
        }
    }
}

// MARK: - Shop table

enum ShopTable {
    /// weights: green, blue, purple, orange
    static func weights(level: Int) -> [Int] {
        switch max(1, min(6, level)) {
        case 1: return [100, 0, 0, 0]
        case 2: return [75, 22, 3, 0]
        case 3: return [55, 30, 13, 2]
        case 4: return [40, 35, 20, 5]
        case 5: return [25, 35, 28, 12]
        default: return [15, 32, 33, 20]
        }
    }

    static func levelCost(from level: Int) -> Int {
        switch level {
        case 1: return 2
        case 2: return 4
        case 3: return 8
        case 4: return 12
        case 5: return 16
        default: return 0
        }
    }

    static let rerollCost = 2
    static let shopSize = 4
    static let handLimit = 9
    static let maxLevel = 6
}

// MARK: - Faction bonds

struct Bond: Identifiable {
    let faction: Faction
    let tier: Int
    let title: String

    var id: String { "\(faction.rawValue)-\(tier)" }

    static let all: [Bond] = [
        Bond(faction: .guardian, tier: 1, title: "护盾破裂时攻击 +2"),
        Bond(faction: .guardian, tier: 2, title: "护盾破裂时攻击 +4，全队护甲 +2"),
        Bond(faction: .infiltrator, tier: 1, title: "潜伏者阵亡时全队攻击 +1"),
        Bond(faction: .infiltrator, tier: 2, title: "潜伏者阵亡时全队攻击 +2"),
        Bond(faction: .ghost, tier: 1, title: "幽灵全灭时召唤钢铁终结者"),
        Bond(faction: .ghost, tier: 2, title: "幽灵阵亡时召唤紫色钢铁终结者"),
        Bond(faction: .intel, tier: 1, title: "谍报被攻击时全队生命 +1"),
        Bond(faction: .intel, tier: 2, title: "谍报被攻击时全队生命 +2"),
        Bond(faction: .eye, tier: 1, title: "开战对敌方前排造成 2 点伤害"),
        Bond(faction: .eye, tier: 2, title: "开战对敌方前排造成 4 点伤害")
    ]

    static func title(faction: Faction, tier: Int) -> String {
        all.first { $0.faction == faction && $0.tier == tier }?.title ?? ""
    }
}
