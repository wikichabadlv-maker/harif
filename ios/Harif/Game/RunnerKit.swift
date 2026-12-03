/// Generated: which sculpted models stand where, and how to fit them to the street.
struct RunnerKit {
    let file: String
    let scale: Double
    let front: Double
    let mid: Double
    let low: Double

    init(_ file: String, _ scale: Double, front: Double, mid: Double, low: Double) {
        self.file = file; self.scale = scale; self.front = front; self.mid = mid; self.low = low
    }

    static let houses: [[RunnerKit]] = [
        [RunnerKit("b3_1Story", 2.9, front: 1.09, mid: -0.01, low: -0.02), RunnerKit("b3_2Story", 2.9, front: 1.45, mid: 0.00, low: -0.00), RunnerKit("b3_1Story_RoundRoof", 2.9, front: 1.07, mid: -0.01, low: -0.02), RunnerKit("b3_2Story_RoundRoof", 2.9, front: 1.07, mid: -0.01, low: -0.02), RunnerKit("b3_2Story_Balcony", 2.9, front: 1.45, mid: 0.00, low: -0.00), RunnerKit("b3_2Story_Columns", 2.9, front: 1.41, mid: 0.00, low: -0.01)],
        [RunnerKit("mv_House_1", 2.6, front: 1.32, mid: 0.00, low: -0.00), RunnerKit("mv_House_2", 2.6, front: 1.35, mid: -0.01, low: -0.00), RunnerKit("mv_House_3", 2.9, front: 1.06, mid: -0.01, low: 0.00), RunnerKit("mv_Blacksmith", 2.2, front: 1.62, mid: -0.62, low: -0.00), RunnerKit("mv_Mill", 2.4, front: 1.39, mid: 0.01, low: 0.00), RunnerKit("mv_House_1", 2.9, front: 1.32, mid: 0.00, low: -0.00)],
        [RunnerKit("b2_Building1_Small", 2.2, front: 1.37, mid: 0.00, low: -0.00), RunnerKit("b2_Building2_Small", 2.2, front: 1.25, mid: 0.00, low: -0.02), RunnerKit("b2_Building3_Small", 2.2, front: 2.20, mid: -0.01, low: -0.01), RunnerKit("b2_Building4", 1.9, front: 1.93, mid: 0.00, low: -0.01)],
        [RunnerKit("b3_4Story", 2.9, front: 1.45, mid: 0.18, low: -0.00), RunnerKit("b3_6Story_Stack", 2.9, front: 1.42, mid: 0.00, low: -0.00), RunnerKit("b3_3Story_Balcony", 2.9, front: 1.43, mid: 0.00, low: -0.00), RunnerKit("b3_4Story_Center", 2.9, front: 1.45, mid: 0.00, low: -0.00), RunnerKit("b3_3Story_Small", 3.2, front: 0.84, mid: -0.01, low: -0.01)],
        [RunnerKit("b3_4Story", 2.9, front: 1.45, mid: 0.18, low: -0.00), RunnerKit("b3_2Story_Sign", 2.9, front: 1.07, mid: -0.01, low: -0.02), RunnerKit("b3_3Story_Balcony", 2.9, front: 1.43, mid: 0.00, low: -0.00), RunnerKit("b3_6Story_Stack", 2.9, front: 1.42, mid: 0.00, low: -0.00), RunnerKit("b3_4Story_Center", 2.9, front: 1.45, mid: 0.00, low: -0.00), RunnerKit("b3_2Story", 2.9, front: 1.45, mid: 0.00, low: -0.00)],
    ]
    static let greens: [[RunnerKit]] = [
        [RunnerKit("np_PalmTree_1", 1.6, front: 1.54, mid: 0.17, low: -0.02), RunnerKit("np_PalmTree_3", 1.7, front: 1.36, mid: 0.17, low: -0.02)],
        [RunnerKit("np_CommonTree_1", 1.7, front: 1.60, mid: 0.02, low: -0.04), RunnerKit("np_CommonTree_3", 1.6, front: 0.77, mid: -0.06, low: -0.07)],
        [RunnerKit("sp_Streetlight_Double", 4.6, front: 0.16, mid: -0.01, low: -0.00)],
        [RunnerKit("sp_Streetlight_Double", 4.6, front: 0.16, mid: -0.01, low: -0.00)],
        [RunnerKit("np_BirchTree_1", 1.6, front: 0.57, mid: 0.03, low: -0.01), RunnerKit("np_CommonTree_3", 1.6, front: 0.77, mid: -0.06, low: -0.07), RunnerKit("sp_Streetlight_Double", 4.6, front: 0.16, mid: -0.01, low: -0.00)],
    ]
    static let barrel = RunnerKit("mv_Barrel", 5.6, front: 0.08, mid: 0.00, low: 0.00)
    static let cart = RunnerKit("mv_Cart", 1.9, front: 0.61, mid: 0.00, low: -0.00)
    static let fence = RunnerKit("pf_Fence", 0.58, front: 0.07, mid: 0.04, low: -0.01)
    static let coin = RunnerKit("pf_Coin", 0.8, front: 0.11, mid: 0.01, low: -0.39)
}
