// Bounded exact search for n=7, optionally retaining weights from the six-weight seed.
#include <algorithm>
#include <array>
#include <bit>
#include <bitset>
#include <chrono>
#include <cstdint>
#include <iostream>
#include <string>
#include <vector>

constexpr int max_sum = 1093;
constexpr int n = 7;
constexpr std::array seed{4, 10, 12, 15, 81, 142};
using Differences = std::bitset<3 * max_sum + 1>;

Differences add_weight(const Differences& bits, int weight) {
    return bits | (bits << weight) | (bits << (2 * weight)) | (bits << (3 * weight));
}

bool forbidden(const Differences& bits, int sum, int weight) {
    return bits[sum + weight] || (sum >= weight && bits[sum - weight]) ||
           (sum >= 2 * weight && bits[sum - 2 * weight]);
}

struct Search {
    int bound;
    std::array<std::uint64_t, n> nodes{};
    std::uint64_t valid = 0;
    std::vector<int> best;
    int best_sum = max_sum + 1;

    void visit(std::vector<int>& weights, const Differences& bits, int sum, int last) {
        int depth = static_cast<int>(weights.size());
        int left = n - depth;
        int limit = (bound - sum - left * (left - 1) / 2) / left;
        for (int w = last + 1; w <= limit; ++w) {
            ++nodes[depth];
            if (forbidden(bits, sum, w)) {
                continue;
            }
            weights.push_back(w);
            if (left > 1) {
                visit(weights, add_weight(bits, w), sum + w, w);
            } else {
                ++valid;
                if (sum + w <= best_sum) {
                    auto sorted = weights;
                    std::sort(sorted.begin(), sorted.end());
                    if (sum + w < best_sum || sorted < best) {
                        best_sum = sum + w;
                        best = sorted;
                    }
                }
            }
            weights.pop_back();
        }
    }
};

int main(int argc, char** argv) {
    int bound, retain;
    if (argc != 3) {
        std::cerr << "usage: phase3_search BOUND RETAIN\n";
        return 2;
    }
    try {
        bound = std::stoi(argv[1]);
        retain = std::stoi(argv[2]);
    } catch (const std::exception&) {
        return 2;
    }
    if (retain < 0 || retain > 5 || bound < 1 || bound > max_sum) {
        return 2;
    }
    Search search{bound, {}, 0, {}, max_sum + 1};
    auto start = std::chrono::steady_clock::now();
    for (unsigned int mask = 0; mask < (1u << seed.size()); ++mask) {
        if (std::popcount(mask) != retain) {
            continue;
        }
        std::vector<int> prefix;
        prefix.reserve(n);
        Differences bits{1};
        int sum = 0;
        for (unsigned int i = 0; i < seed.size(); ++i) {
            if (mask & (1u << i)) {
                const int w = seed[i];
                if (forbidden(bits, sum, w)) {
                    return 1;
                }
                prefix.push_back(w);
                sum += w;
                bits = add_weight(bits, w);
            }
        }
        search.visit(prefix, bits, sum, 0);
    }
    std::cout << "{\"bound\":" << bound << ",\"retain\":" << retain
              << ",\"checked\":[";
    for (int i = retain; i < n; ++i) {
        std::cout << (i == retain ? "" : ",") << search.nodes[i];
    }
    std::cout << "],\"valid_with_anchor_multiplicity\":" << search.valid << ",\"best\":";
    if (search.best.empty()) {
        std::cout << "null";
    } else {
        std::cout << "{\"sum\":" << search.best_sum << ",\"weights\":[";
        for (int i = 0; i < n; ++i) {
            std::cout << (i == 0 ? "" : ",") << search.best[i];
        }
        std::cout << "]}";
    }
    std::cout << ",\"seconds\":"
              << std::chrono::duration<double>(std::chrono::steady_clock::now() - start).count()
              << "}\n";
}
