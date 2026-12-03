"""State pattern for deciding whether a training session accepts a player."""
from typing import Protocol


class EnrollmentState(Protocol):
    def result(self, free_places: int) -> str: ...


class OpenEnrollment:
    def result(self, free_places: int) -> str:
        return "registered" if free_places > 0 else "full"


class ClosedEnrollment:
    def result(self, free_places: int) -> str:
        return "closed"


class EnrollmentService:
    def __init__(self, state: EnrollmentState):
        self.state = state

    def register(self, free_places: int, already_enrolled: bool = False) -> str:
        """Choose the outcome. Only the SQLite transaction can save a registration."""
        if free_places < 0:
            raise ValueError("free_places must be nonnegative")
        if already_enrolled:
            return "alreadyEnrolled"
        return self.state.result(free_places)


if __name__ == "__main__":
    enrollment = EnrollmentService(OpenEnrollment())
    print(enrollment.register(7), enrollment.register(0), enrollment.register(0, True))
    enrollment.state = ClosedEnrollment()
    print(enrollment.register(7))
