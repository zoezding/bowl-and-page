import API
import Foundation

/// The chapter challenges. All of it is only for someone who is signed in.
extension Handlers {
    func getChallenges(_ input: Operations.GetChallenges.Input) async throws -> Operations.GetChallenges.Output {
        guard let browser = Visitor.current.browser, let theirs = try await diary.challenges(in: browser, at: .now)
        else { return .notFound }
        return .ok(.init(body: .json(theirs.map(asked))))
    }

    func startChallenge(
        _ input: Operations.StartChallenge.Input
    ) async throws -> Operations.StartChallenge.Output {
        let chapter = input.path.chapter
        guard let questions = challengeQuestions.pick(for: chapter), let browser = Visitor.current.browser,
            let challenge = try await diary.startChallenge(of: chapter, asking: questions, in: browser, at: .now)
        else { return .notFound }
        return .ok(.init(body: .json(asked(challenge))))
    }

    func answerChallenge(
        _ input: Operations.AnswerChallenge.Input
    ) async throws -> Operations.AnswerChallenge.Output {
        guard case .json(let new) = input.body, let question = challengeQuestions[new.question],
            let browser = Visitor.current.browser
        else { return .notFound }
        guard question.choices.contains(new.choice) else { return .unprocessableContent }
        let answered = try await diary.answerChallenge(
            of: input.path.chapter, question.id, isRight: new.choice == question.answer, in: browser, at: .now
        )
        guard let answered else { return .notFound }
        let reply = Components.Schemas.ChallengeReply(
            right: answered.wasRight, answer: question.answer, section: question.section,
            challenge: asked(answered.challenge)
        )
        return .ok(.init(body: .json(reply)))
    }

    func pressStamp(_ input: Operations.PressStamp.Input) async throws -> Operations.PressStamp.Output {
        guard case .json(let new) = input.body else { return .badRequest }
        let press = Challenge.Press(force: new.force, angle: new.angle, across: new.across, down: new.down)
        guard press.isPossible else { return .badRequest }
        guard let browser = Visitor.current.browser,
            let challenge = try await diary.stamp(
                input.path.chapter, pressing: press, in: browser, from: timeZone(ofBrowser: new.timeZone), at: .now
            )
        else { return .notFound }
        return .ok(.init(body: .json(asked(challenge))))
    }

    /// With the question that is up, but never with its answer. Without one before it's over, `content/` doesn't
    /// have that question any more, and the page starts a new challenge.
    private func asked(_ challenge: Challenge) -> Components.Schemas.Challenge {
        let question = challenge.next.flatMap { challengeQuestions[$0] }
        return .init(
            chapter: challenge.chapter,
            right: challenge.right,
            question: question.map {
                .init(id: $0.id, text: $0.text, choices: $0.choices, foods: $0.foods ?? [])
            },
            earnedWith: challenge.earnedWith,
            stamp: challenge.stamp.map {
                .init(
                    force: $0.press.force, angle: $0.press.angle, across: $0.press.across, down: $0.press.down,
                    date: $0.date
                )
            }
        )
    }
}
