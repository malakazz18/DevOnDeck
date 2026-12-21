package com.devondeck.backend.service;

import com.devondeck.backend.dto.ProfileDTO.*;
import com.devondeck.backend.entity.Developer;
import com.devondeck.backend.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;
import java.util.List;
import java.util.function.Function;

@Service
@Transactional(readOnly = true)
public class ProfileService {
    private final DeveloperRepository developers;
    private final UserRepository users;

    private final DeveloperActivityRepository activities;

    public ProfileService(DeveloperRepository developers, UserRepository users, DeveloperActivityRepository activities) {
        this.activities = activities;
        this.developers = developers;
        this.users = users;
    }

    private Developer own(long userId) {
        return developers.findByUserId(userId).orElseThrow(() -> new ResponseStatusException(NOT_FOUND));
    }

    public ProfileView mine(long userId) { return ProfileView.from(own(userId)); }

    public <T> List<T> directory(Function<Developer, T> toResponse) {
        return developers.findAll().stream().map(toResponse).toList();
    }

    @Transactional
    public ProfileView one(long id, long viewerId) {
        var profile = developers.findById(id).orElseThrow(() -> new ResponseStatusException(NOT_FOUND));
        long ownerId = profile.getUser().getId();
        if (ownerId != viewerId) activities.recordView(ownerId, viewerId);
        return ProfileView.from(profile);
    }

    @Transactional
    public ProfileView create(long userId, ProfileInput input) {
        var user = users.findLockedById(userId).orElseThrow(() -> new ResponseStatusException(UNAUTHORIZED));
        if (developers.findByUserId(userId).isPresent()) throw new ResponseStatusException(CONFLICT);
        var profile = new Developer();
        profile.setUser(user);
        profile.apply(input);
        return ProfileView.from(developers.save(profile));
    }

    @Transactional
    public ProfileView update(long userId, ProfileInput input) {
        var profile = own(userId);
        profile.apply(input);
        return ProfileView.from(profile);
    }

    @Transactional
    public void delete(long userId) { developers.delete(own(userId)); }
}
