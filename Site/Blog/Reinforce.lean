import VersoBlog
import Site.Embed

open Verso Genre Blog

#doc (Post) "REINFORCE: From Rewards to Gradients" =>

%%%
authors := ["Nicolas Grislain"]
date := { year := 2026, month := 12, day := 04 }
%%%

:::hero "The exact gradient steadily increases the chance of showing signup page A. The sampled REINFORCE curve sometimes moves the other way." "static/blog/reinforce/thumbnail.png"
:::

A website can show one of two signup pages to each visitor. It wants more signups, but it only gets feedback on the page it shows. How can that feedback tell it which page to show more often? REINFORCE turns the observed rewards into a gradient.

# What are we optimizing?

At step $`t`, the agent sees a state $`s_t` and draws an action $`a_t` from a policy $`\pi_\theta(\cdot \mid s_t)`. The environment responds with a reward $`r_t` and a new state. An episode is one run of this loop. Write $`\tau` for its full record, $`T` for the number of steps, and $`R(\tau) = \sum_{t=0}^{T-1}r_t` for its total reward. We want to maximize

$$`J(\theta) = \mathbb{E}_{\tau\sim P_\theta}[R(\tau)].`

The policy can use different action probabilities in different states. There is no discounting here. The reward for a given trajectory is fixed; changing the policy changes how often that trajectory occurs.

# Deriving REINFORCE

For discrete trajectories, write the expectation as a sum. Then use $`\nabla_\theta P_\theta = P_\theta \nabla_\theta \log P_\theta` on trajectories of positive probability:

$$`\begin{aligned}
\nabla_\theta J
  &= \sum_\tau R(\tau)\,\nabla_\theta P_\theta(\tau) \\
  &= \mathbb{E}_{\tau\sim P_\theta}
     [R(\tau)\,\nabla_\theta\log P_\theta(\tau)].
\end{aligned}`

The probability of a trajectory is a product of the starting-state probability, the policy's action probabilities, and the environment's transition and reward probabilities. Only the policy depends on $`\theta`. Taking the log turns the product into a sum, so $`\nabla_\theta\log P_\theta(\tau) = \sum_t \nabla_\theta\log\pi_\theta(a_t\mid s_t)`. We can also drop rewards that came _before_ each action: given the history up to that action, the earlier rewards are fixed and the expected score $`\nabla_\theta\log\pi_\theta(a_t\mid s_t)` is zero, since the action probabilities sum to one.

That leaves the _reward to go_, $`G_t=\sum_{k=t}^{T-1}r_k`. Run $`N` episodes with the current policy and average:

$$`\hat g = \frac{1}{N}\sum_{i=1}^N \sum_t
 G_t^{(i)}\,\nabla_\theta\log\pi_\theta(a_t^{(i)}\mid s_t^{(i)}).`

This is REINFORCE. Update $`\theta\leftarrow\theta+\eta\hat g`, where $`\eta` is the learning rate. This is stochastic gradient ascent on $`J`, or gradient descent on $`-J`. If we can calculate $`J` directly, we can use $`\nabla_\theta J` in the same update. At a fixed $`\theta`, the expected REINFORCE gradient is exactly that gradient. A finite batch can give a very different answer.

# A one-step bandit

Each visit is one episode: show page A or B and get a reward of $`1` for a signup, or zero otherwise. This is a two-armed bandit. Let $`p = 1/(1+e^{-\theta})` be the probability of showing A. To compare the updates, suppose we know the signup rates: $`20\%` for A and $`10\%` for B. We can calculate the expected reward and differentiate it:

$$`J=0.20p+0.10(1-p), \qquad \frac{dJ}{d\theta}=0.10p(1-p).`

The exact update always nudges the policy toward A. REINFORCE sees only the page it showed and whether the visitor signed up. A signup on A contributes $`1-p` to the gradient estimate. A signup on B contributes $`-p`. No signup gives zero.

At $`p=0.5`, one visitor gives $`+0.5` with probability $`0.10`, $`-0.5` with probability $`0.05`, and zero otherwise. The mean is $`0.025`, exactly the gradient above. A signup on B can still move the policy in the opposite direction on any given update.

# Try both updates

Both curves start at the same $`p`, use a learning rate of $`1`, and update the logit $`\theta`. The dashed curve draws a fresh batch of visitors at the current $`p`, then updates the policy. Try one visitor per update and watch for steps in the wrong direction. With a larger batch, the sampled curve usually tracks the exact one more closely.

:::figframe "static/blog/reinforce/gradient-comparison.html" "560"
:::

[Open the figure on its own](static/blog/reinforce/gradient-comparison.html).

If you know the environment and can compute the expected return cheaply, differentiating it saves you the sampling noise. In a small known Markov decision process, you can also compute the expectation by working backward from the terminal states. When you only have a simulator or real episodes, REINFORCE needs just the rewards and the policy's log-probability gradients. The price is the spread between runs, especially when the reward is rare.

[Williams's original REINFORCE paper (1992)](https://doi.org/10.1007/BF00992696)
